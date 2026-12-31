import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:turnia/core/agenda.dart';
import 'package:turnia/data/database.dart';
import 'package:turnia/data/backup.dart';

void main() {
  final start = DateTime(2026, 1, 1);
  final settings = Automation(
    completed: true,
    autoComplete: true,
    autoFrom: start,
    rules: [
      WorkRule(start, {for (var i = 1; i <= 5; i++) i: const Slot(420, 900)}),
    ],
  );
  test('Feriados fijos, móviles y compensación dominical', () {
    final h = panamaHolidays(2026);
    expect(h[DateTime(2026, 2, 17)], 'Martes de Carnaval');
    expect(h[DateTime(2026, 4, 3)], 'Viernes Santo');
    expect(h[DateTime(2026, 2, 16)], isNull);
    expect(h[DateTime(2026, 4, 2)], isNull);
    expect(h[DateTime(2026, 12, 21)], contains('compensatorio'));
    expect(panamaHolidays(2024)[DateTime(2024, 7, 1)], contains('posesión'));
    expect(panamaHolidays(2027)[DateTime(2027, 7, 1)], isNull);
  });
  test('Reglas por vigencia, pausa y consultas sin materialización', () {
    var a = Agenda(automation: settings);
    expect(a.onDay(DateTime(2026, 1, 5)).single.slot.start, 420);
    expect(a.onDay(DateTime(2026, 1, 1)), isEmpty);
    a = a.copy(
      automation: settings.copy(
        rules: [
          ...settings.rules,
          WorkRule(DateTime(2026, 2, 1), {1: const Slot(600, 1080)}),
        ],
      ),
    );
    expect(a.onDay(DateTime(2026, 1, 5)).single.slot.start, 420);
    expect(a.onDay(DateTime(2026, 2, 2)).single.slot.start, 600);
    expect(a.between(start, DateTime(2028)).length, greaterThan(60));
    expect(a.shifts, isEmpty);
  });
  test('Extra en feriado, doblaje y conflicto recurrente', () {
    var a = Agenda(automation: settings);
    a = a.update([
      Shift(
        day: DateTime(2026, 12, 25),
        slot: const Slot(420, 900),
        kind: Kind.extra,
        rate: 10000,
      ),
    ]);
    expect(a.onDay(DateTime(2026, 12, 25)).length, 1);
    expect(isDouble(a.onDay(DateTime(2026, 12, 25))), false);
    a = a.update([
      Shift(
        day: DateTime(2026, 1, 5),
        slot: const Slot(900, 1380),
        kind: Kind.extra,
      ),
    ]);
    expect(isDouble(a.onDay(DateTime(2026, 1, 5))), true);
    expect(
      () => a.update([
        Shift(
          day: DateTime(2026, 1, 6),
          slot: const Slot(420, 900),
          kind: Kind.extra,
        ),
      ]),
      throwsA(isA<Rule>()),
    );
    expect(
      () => a.update([
        Shift(
          day: DateTime(2026, 12, 25),
          slot: const Slot(900, 1380),
          kind: Kind.normal,
        ),
      ]),
      throwsA(isA<Rule>()),
    );
  });
  test('Modificar y borrar jornada virtual conserva excepciones y copia', () {
    var a = Agenda(automation: settings);
    final virtual = a.onDay(DateTime(2026, 1, 5)).single;
    a = a.update([virtual.edit(slot: const Slot(480, 960))]);
    expect(a.onDay(virtual.day).single.slot.start, 480);
    expect(Backup.decode(Backup.encode(a)).onDay(virtual.day).length, 1);
    a = a.update([], remove: {virtual.id});
    expect(a.onDay(virtual.day), isEmpty);
  });
  test('Confirmar al terminar, nocturno, cancelado y reversión manual', () {
    final night = Shift(
      day: DateTime(2026, 1, 5),
      slot: const Slot(1380, 420),
      kind: Kind.extra,
      rate: 2500,
    );
    var a = Agenda(automation: settings).update([night]);
    expect(
      a.reconcile(DateTime(2026, 1, 6, 6, 59)).shifts.single.status,
      Status.pending,
    );
    a = a.reconcile(DateTime(2026, 1, 6, 7));
    expect(a.period(start).generated, 2500);
    expect(a.history.last.reason, 'Confirmación automática');
    expect(a.history.last.time, DateTime(2026, 1, 6, 7).toUtc());
    expect(identical(a, a.reconcile(DateTime(2026, 1, 7))), true);
    a = a.update([a.shifts.single.edit(status: Status.pending)]);
    expect(
      a.reconcile(DateTime(2026, 1, 8)).shifts.single.status,
      Status.pending,
    );
    final moved = Agenda(automation: settings)
        .update([night.edit(day: DateTime(2026, 2, 2))]);
    expect(
      moved.reconcile(DateTime(2026, 1, 6)).shifts.single.status,
      Status.pending,
    );
    expect(
      Agenda(automation: settings.copy(autoComplete: false))
          .update([night])
          .reconcile(DateTime(2026, 1, 7))
          .shifts
          .single
          .status,
      Status.pending,
    );
    expect(
      Agenda(automation: settings)
          .update([night.edit(status: Status.cancelled)])
          .reconcile(DateTime(2026, 1, 7))
          .shifts
          .single
          .status,
      Status.cancelled,
    );
  });
  test('Migración v1 preserva filas y persiste configuración nueva', () async {
    final folder = await Directory.systemTemp.createTemp('turnia-migration-');
    final file = File('${folder.path}/agenda.sqlite');
    final raw = sqlite.sqlite3.open(file.path);
    raw.execute(
      'CREATE TABLE jornadas (id TEXT PRIMARY KEY, day TEXT, kind TEXT, start INTEGER, end INTEGER, status TEXT, note TEXT, rate INTEGER, created TEXT, updated TEXT)',
    );
    raw.execute(
      'CREATE TABLE pagos (id TEXT PRIMARY KEY, worked TEXT, received TEXT, amount INTEGER)',
    );
    raw.execute(
      'CREATE TABLE cambios (id TEXT PRIMARY KEY, shiftId TEXT, payload TEXT)',
    );
    raw.execute('CREATE TABLE plantillas (id TEXT PRIMARY KEY, payload TEXT)');
    raw.execute('CREATE TABLE ajustes (id INTEGER PRIMARY KEY, payload TEXT)');
    raw.execute(
      "INSERT INTO pagos VALUES('old','2025-12-01','2026-01-01',100)",
    );
    raw.execute('PRAGMA user_version=1');
    raw.close();
    final db = TurniaDb.file(file);
    final a = await db.load();
    expect(a.payments.single.id, 'old');
    await db.save(a, a.copy(automation: settings.copy(name: 'Ana')));
    await db.close();
    final reopened = TurniaDb.file(file);
    expect((await reopened.load()).automation.name, 'Ana');
    expect((await reopened.load()).payments.single.amount, 100);
    await reopened.close();
    await folder.delete(recursive: true);
  });
}
