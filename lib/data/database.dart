import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../core/agenda.dart';
import '../features/google_calendar/store.dart';

Variable<String> variable(String value) => Variable<String>(value);

abstract interface class Store {
  Future<Agenda> load();
  Future<void> save(Agenda previous, Agenda next);
}

/// The SQL schema and the mapping are kept together. Drift owns the transaction
/// and the background connection. Rows are updated only when their model changes.
class TurniaDb extends GeneratedDatabase implements Store {
  TurniaDb(super.executor);
  factory TurniaDb.file(File file) =>
      TurniaDb(NativeDatabase.createInBackground(file));
  @override
  int get schemaVersion => 3;
  @override
  Iterable<TableInfo> get allTables => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await customStatement(
          'CREATE TABLE automatizacion (id INTEGER PRIMARY KEY CHECK(id=1), payload TEXT NOT NULL)',
        );
      }
      if (from < 3) {
        for (final sql in integrationSchema) {
          await customStatement(sql);
        }
      }
    },
    onCreate: (m) async {
      for (final sql in [
        ...integrationSchema,
        'CREATE TABLE jornadas (id TEXT PRIMARY KEY, day TEXT NOT NULL, kind TEXT NOT NULL, start INTEGER NOT NULL, end INTEGER NOT NULL, status TEXT NOT NULL, note TEXT NOT NULL, rate INTEGER NOT NULL CHECK(rate>=0), created TEXT NOT NULL, updated TEXT NOT NULL)',
        'CREATE INDEX fecha ON jornadas(day,start)',
        'CREATE TABLE pagos (id TEXT PRIMARY KEY, worked TEXT NOT NULL, received TEXT NOT NULL, amount INTEGER NOT NULL CHECK(amount>0), UNIQUE(worked,received,amount))',
        'CREATE TABLE cambios (id TEXT PRIMARY KEY, shiftId TEXT NOT NULL, payload TEXT NOT NULL)',
        'CREATE TABLE plantillas (id TEXT PRIMARY KEY, payload TEXT NOT NULL)',
        'CREATE TABLE automatizacion (id INTEGER PRIMARY KEY CHECK(id=1), payload TEXT NOT NULL)',
        'CREATE TABLE ajustes (id INTEGER PRIMARY KEY CHECK(id=1), payload TEXT NOT NULL)',
      ]) {
        await customStatement(sql);
      }
    },
  );
  Future<List<Json>> _rows(String table) async => (await customSelect(
    'SELECT * FROM $table ORDER BY rowid',
  ).get()).map((r) => r.data).toList();
  @override
  Future<Agenda> load() async {
    final settings = await _rows('ajustes');
    final automation = await _rows('automatizacion');
    return Agenda.read({
      'automation': automation.isEmpty
          ? null
          : jsonDecode(automation.single['payload']),
      'prefs': settings.isEmpty
          ? jsonDecode(jsonEncode(const Preferences()))
          : jsonDecode(settings.single['payload']),
      'shifts': await _rows('jornadas'),
      'payments': await _rows('pagos'),
      'history': [
        for (final r in await _rows('cambios')) jsonDecode(r['payload']),
      ],
      'plans': [
        for (final r in await _rows('plantillas')) jsonDecode(r['payload']),
      ],
    });
  }

  Future<void> _sync<T>(
    String table,
    List<T> old,
    List<T> next,
    String Function(T) key,
    Json Function(T) row,
  ) async {
    if (identical(old, next)) return;
    final prior = {for (final v in old) key(v): v};
    final keys = next.map(key).toSet();
    for (final k in prior.keys.where((k) => !keys.contains(k))) {
      await customStatement('DELETE FROM $table WHERE id=?', [k]);
    }
    for (final v in next) {
      if (identical(prior[key(v)], v)) continue;
      final fields = row(v);
      final columns = fields.keys.map((k) => '"$k"').join(',');
      final values = List.filled(fields.length, '?').join(',');
      await customStatement(
        'INSERT OR REPLACE INTO $table ($columns) VALUES ($values)',
        fields.values.toList(),
      );
    }
  }

  @override
  Future<void> save(Agenda previous, Agenda next) => transaction(() async {
    check(
      jsonEncode(await load()) == jsonEncode(previous),
      "La agenda cambió. Vuelve a intentarlo.",
    );
    await _sync(
      'jornadas',
      previous.shifts,
      next.shifts,
      (s) => s.id,
      (s) => s.toJson(),
    );
    await _sync(
      'pagos',
      previous.payments,
      next.payments,
      (p) => p.id,
      (p) => p.toJson(),
    );
    await _sync(
      'cambios',
      previous.history,
      next.history,
      (c) => c.id,
      (c) => {'id': c.id, 'shiftId': c.shiftId, 'payload': jsonEncode(c)},
    );
    await _sync(
      'plantillas',
      previous.plans,
      next.plans,
      (p) => p.name,
      (p) => {'id': p.name, 'payload': jsonEncode(p)},
    );
    if (previous.automation != next.automation) {
      await customStatement(
        'INSERT OR REPLACE INTO automatizacion VALUES(1,?)',
        [jsonEncode(next.automation.toJson())],
      );
    }
    if (previous.prefs != next.prefs) {
      await customStatement('INSERT OR REPLACE INTO ajustes VALUES(1,?)', [
        jsonEncode(next.prefs),
      ]);
    }
    await queueCalendar(next);
  });
}
