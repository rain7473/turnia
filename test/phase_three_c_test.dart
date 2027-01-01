import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:turnia/core/agenda.dart';
import 'package:turnia/data/database.dart';
import 'package:turnia/features/photo_import/domain.dart';
import 'package:turnia/features/google_calendar/domain.dart';
import 'package:turnia/features/google_calendar/service.dart';
import 'package:turnia/features/google_calendar/store.dart';

// A transport double only. These tests do not authenticate with Google or run OCR.
class CalendarTransport extends CalendarApi {
  CalendarTransport() : super('test@example.com');
  final events = <String, Json>{};
  bool offline = false, loseInsertResponse = false;
  int inserts = 0, updates = 0, deletes = 0, version = 0;
  int calendarCreates = 0, calls = 0;
  bool hasCalendar = false;
  @override
  Future<Json?> request(
    String method,
    String path, {
    Json? body,
    String? etag,
    Map<String, String>? query,
    bool missing = false,
    bool retryAuth = true,
    bool userInfo = false,
  }) async {
    calls++;
    if (offline) throw const SocketException('offline');
    if (userInfo) {
      return {
        'email': 'test@example.com',
        'sub': 'account',
        'email_verified': true,
      };
    }
    if (path == '/users/me/calendarList') {
      return {
        'items': [
          if (hasCalendar)
            {
              'id': 'calendar@test',
              'description': calendarMarker,
              'accessRole': 'owner',
            },
        ],
      };
    }
    if (path == '/calendars' && method == 'POST') {
      calendarCreates++;
      hasCalendar = true;
      return {'id': 'calendar@test', 'description': calendarMarker};
    }
    if (path == '/calendars/calendar%40test') {
      return {'id': 'calendar@test', 'description': calendarMarker};
    }
    if (path.endsWith('/events') && method == 'GET') {
      return {'items': events.values.toList()};
    }
    if (path.endsWith('/events') && method == 'POST') {
      inserts++;
      final id = body!['id'] as String;
      if (events.containsKey(id)) throw const CalendarHttpFailure(409);
      final created = <String, dynamic>{...body, 'etag': '"${++version}"'};
      events[id] = jsonDecode(jsonEncode(created)) as Json;
      if (loseInsertResponse) {
        loseInsertResponse = false;
        throw const SocketException('lost response');
      }
      return created;
    }
    final id = Uri.decodeComponent(path.split('/').last);
    final remote = events[id];
    if (method == 'GET') {
      return remote == null ? null : jsonDecode(jsonEncode(remote)) as Json;
    }
    if (remote != null && remote['etag'] != etag) {
      throw const CalendarHttpFailure(412);
    }
    if (method == 'PATCH') {
      updates++;
      return events[id] = {...remote!, ...body!, 'etag': '"${++version}"'};
    }
    if (method == 'DELETE') {
      deletes++;
      events.remove(id);
      return {};
    }
    throw StateError('$method $path');
  }

  @override
  void close() {}
  void dispose() => super.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final today = date(DateTime.now());
  final monday = DateTime(2027, 1, 4);
  final regular = Automation(
    rules: [
      WorkRule(DateTime(2027), {1: const Slot(420, 900)}),
    ],
  );
  final config = const CalendarConfig(
    email: 'test@example.com',
    account: 'account',
    calendar: 'calendar@test',
    enabled: true,
  );
  Future<TurniaDb> database() async {
    final folder = await Directory.systemTemp.createTemp('turnia-3c-');
    final db = TurniaDb.file(File('${folder.path}/test.sqlite'));
    addTearDown(() async {
      await db.close();
      await folder.delete(recursive: true);
    });
    await db.load();
    return db;
  }

  ImportRow reviewed(DateTime day, Slot slot, Kind kind) => ImportRow(
    day: day,
    slot: slot,
    kind: kind,
    selected: true,
    reviewed: true,
  );

  test('OCR conservador: fechas, alias local, noche e incertidumbre sin inventar tablas', () {
    final parsed = parseSchedule(
      '4 07:00-15:00\n5 N\n31/02/2027 07:00-15:00\nANA 4 5 6\n7 DESCONOCIDO\n2027-01-08 23:00-07:00',
      DateTime(2027, 1),
      {'N': const ImportAlias(Kind.extra, Slot(1380, 420))},
    );
    expect(parsed[0].day, monday);
    expect(parsed[1].slot!.overnight, true);
    expect(parsed[2].day, isNull);
    expect(parsed[3].day, isNull);
    expect(parsed[3].slot, isNull);
    expect(parsed[4].slot, isNull);
    expect(parsed[5].day, DateTime(2027, 1, 8));
    expect(parsed.every((r) => !r.selected && !r.reviewed), true);
    expect(parseSchedule('4 N', monday, {}).single.slot, isNull);
  });
  test('Importación exige selección y revisión; no duplica recurrencias', () {
    final a = Agenda(automation: regular);
    final row = reviewed(monday, const Slot(420, 900), Kind.normal);
    expect(importWarnings(a, [row], row), contains(contains('Duplicado')));
    expect(() => applyImport(a, [row]), throwsA(isA<Rule>()));
    row.slot = const Slot(900, 1380);
    row.kind = Kind.extra;
    row.reviewed = false;
    expect(() => applyImport(a, [row]), throwsA(isA<Rule>()));
    row.reviewed = true;
    expect(isDouble(applyImport(a, [row]).onDay(monday)), true);
    final duplicate = reviewed(monday, row.slot!, row.kind);
    expect(() => applyImport(a, [row, duplicate]), throwsA(isA<Rule>()));
  });
  test('Importación respeta feriados, días libres y conflictos nocturnos', () {
    final a = Agenda(automation: regular);
    final holiday = DateTime(2027, 1, 1);
    expect(
      () => applyImport(a, [
        reviewed(holiday, const Slot(420, 900), Kind.normal),
      ]),
      throwsA(isA<Rule>()),
    );
    final imported = applyImport(a, [
      reviewed(holiday, const Slot(1380, 420), Kind.extra),
    ]);
    expect(imported.shifts.single.end, DateTime(2027, 1, 2, 7));
    expect(
      () => applyImport(imported, [
        reviewed(DateTime(2027, 1, 2), const Slot(360, 900), Kind.extra),
      ]),
      throwsA(isA<Rule>()),
    );
    expect(
      applyImport(a, [
        reviewed(DateTime(2027, 1, 3), const Slot(420, 900), Kind.extra),
      ]).shifts.length,
      1,
    );
  });
  test('Proyección acota recurrencias, filtra doblajes y preserva zona IANA en cambio DST', () {
    final a = Agenda(automation: regular).update([
      Shift(day: monday, slot: const Slot(900, 1380), kind: Kind.extra),
    ]);
    final only = calendarProjection(
      a,
      config.copy(horizon: 7, categories: {'double'}),
      monday,
    );
    expect(only.length, 2);
    expect(
      calendarProjection(
        a,
        config.copy(horizon: 7, categories: {'normal', 'extra'}),
        monday,
      ),
      isEmpty,
    );
    final night = Shift(
      day: DateTime(2027, 3, 13),
      slot: const Slot(1380, 420),
      kind: Kind.extra,
      note: 'privado',
    );
    final projected = calendarProjection(
      Agenda(shifts: [night]),
      config.copy(zone: 'America/New_York'),
      night.day,
    )[night.id]!;
    final start = DateTime.parse(projected['start']['dateTime'] as String),
        end = DateTime.parse(projected['end']['dateTime'] as String);
    expect(end.difference(start), const Duration(hours: 7));
    expect(jsonEncode(projected), isNot(contains('privado')));
    expect(
      () => calendarProjection(a, config.copy(zone: 'Zona/Inventada'), monday),
      throwsA(isA<Rule>()),
    );
  });
  test('Migración v2 conserva agenda y añade almacén de integración sin credenciales', () async {
    final folder = await Directory.systemTemp.createTemp(
      'turnia-3c-migration-',
    );
    final file = File('${folder.path}/test.sqlite');
    final raw = sqlite.sqlite3.open(file.path);
    for (final sql in [
      'CREATE TABLE jornadas (id TEXT PRIMARY KEY, day TEXT, kind TEXT, start INTEGER, end INTEGER, status TEXT, note TEXT, rate INTEGER, created TEXT, updated TEXT)',
      'CREATE TABLE pagos (id TEXT PRIMARY KEY, worked TEXT, received TEXT, amount INTEGER)',
      'CREATE TABLE cambios (id TEXT PRIMARY KEY, shiftId TEXT, payload TEXT)',
      'CREATE TABLE plantillas (id TEXT PRIMARY KEY, payload TEXT)',
      'CREATE TABLE ajustes (id INTEGER PRIMARY KEY, payload TEXT)',
      'CREATE TABLE automatizacion (id INTEGER PRIMARY KEY, payload TEXT)',
      "INSERT INTO pagos VALUES('existing','2026-01-01','2026-02-01',100)",
      'PRAGMA user_version=2',
    ]) {
      raw.execute(sql);
    }
    raw.close();
    final db = TurniaDb.file(file);
    try {
      expect((await db.load()).payments.single.id, 'existing');
      await db.configureCalendar(config);
      expect((await db.calendarConfig()).account, 'account');
      expect(await db.calendarRows(config), isEmpty);
    } finally {
      await db.close();
      await folder.delete(recursive: true);
    }
  });
  test('Cola atómica persiste offline y se recupera sin duplicar una respuesta perdida', () async {
    final db = await database();
    await db.configureCalendar(config);
    final a = await db.load();
    final s = Shift(day: today, slot: const Slot(1380, 420), kind: Kind.extra);
    final next = a.update([s]);
    await db.save(a, next);
    expect((await db.calendarRows(config)).single['status'], 'pending');
    final transport = CalendarTransport()..offline = true;
    addTearDown(transport.dispose);
    final sync = GoogleCalendarSync(db, apiFactory: (_, _) => transport);
    await sync.drain(force: true);
    expect((await db.load()).shifts.single.id, s.id);
    expect((await db.calendarRows(config)).single['status'], 'pending');
    expect((await db.calendarConfig()).error, isNotEmpty);
    final calls = transport.calls;
    await sync.drain();
    expect(
      transport.calls,
      calls,
      reason: 'El reintento automático respeta el backoff durable.',
    );
    transport.offline = false;
    transport.loseInsertResponse = true;
    await sync.drain(force: true);
    expect(transport.inserts, 1);
    expect((await db.calendarRows(config)).single['status'], 'pending');
    await sync.drain(force: true);
    await sync.drain(force: true);
    expect(transport.inserts, 1);
    expect(transport.events.length, 1);
    expect((await db.calendarRows(config)).single['status'], 'synced');
    expect((await db.calendarConfig()).lastSync, isNotNull);
  });
  test(
    'Mover, actualizar y cancelar conserva vínculo; reactivar usa un ID nuevo',
    () async {
      final db = await database();
      await db.configureCalendar(config);
      var a = await db.load();
      var s = Shift(day: today, slot: const Slot(900, 1380), kind: Kind.extra);
      final transport = CalendarTransport();
      addTearDown(transport.dispose);
      final sync = GoogleCalendarSync(db, apiFactory: (_, _) => transport);
      Future<void> saveShift() async {
        final next = a.update([s]);
        await db.save(a, next);
        a = next;
        await sync.drain(force: true);
      }

      await saveShift();
      final id = transport.events.keys.single;
      s = s.edit(day: plus(today, 1));
      await saveShift();
      expect(transport.events.keys.single, id);
      expect(transport.updates, 1);
      s = s.edit(status: Status.cancelled);
      await saveShift();
      expect(transport.events, isEmpty);
      expect(transport.deletes, 1);
      s = s.edit(status: Status.pending);
      await saveShift();
      expect(transport.events.keys.single, isNot(id));
    },
  );
  test(
    'Edición externa bloquea PATCH y requiere resolución explícita',
    () async {
      final db = await database();
      await db.configureCalendar(config);
      final a = await db.load();
      final s = Shift(
        day: today,
        slot: const Slot(900, 1380),
        kind: Kind.extra,
      );
      final next = a.update([s]);
      await db.save(a, next);
      final transport = CalendarTransport();
      addTearDown(transport.dispose);
      final sync = GoogleCalendarSync(db, apiFactory: (_, _) => transport);
      await sync.drain(force: true);
      final id = transport.events.keys.single;
      transport.events[id] = {
        ...transport.events[id]!,
        'summary': 'Edición externa',
        'etag': 'external',
      };
      await db.save(next, next.update([s.edit(day: plus(today, 2))]));
      await sync.drain(force: true);
      final row = (await db.calendarRows(config)).single;
      expect(row['status'], 'conflict');
      expect(transport.updates, 0);
      expect(transport.events[id]!['summary'], 'Edición externa');
      await sync.useLocal(row);
      expect((await db.calendarRows(config)).single['status'], 'synced');
      expect(transport.updates, 1);
    },
  );
  test('Confirmación de una operación en vuelo no descarta una edición local posterior', () async {
    final db = await database();
    await db.configureCalendar(config);
    final a = await db.load();
    final s = Shift(day: today, slot: const Slot(900, 1380), kind: Kind.extra);
    final next = a.update([s]);
    await db.save(a, next);
    final inFlight = (await db.calendarRows(config)).single;
    await db.save(next, next.update([s.edit(day: plus(today, 1))]));
    await db.acknowledgeEvent(inFlight, 'remote', 'etag');
    final row = (await db.calendarRows(config)).single;
    expect(row['status'], 'pending');
    expect(row['sent'], inFlight['desired']);
    expect(row['desired'], isNot(inFlight['desired']));
    expect(await db.acquireCalendarLock('one'), true);
    expect(await db.acquireCalendarLock('two'), false);
    await db.releaseCalendarLock('one');
  });
  test('Desconectar conservando eventos desactiva sincronización sin borrar jornadas', () async {
    final db = await database();
    await db.configureCalendar(config);
    final a = await db.load();
    await db.save(
      a,
      a.update([
        Shift(day: today, slot: const Slot(900, 1380), kind: Kind.extra),
      ]),
    );
    var revoked = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(integrationChannel, (MethodCall call) async {
          if (call.method == 'revoke') revoked = true;
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(integrationChannel, null),
    );
    final transport = CalendarTransport();
    addTearDown(transport.dispose);
    final sync = GoogleCalendarSync(db, apiFactory: (_, _) => transport);
    await sync.drain(force: true);
    await sync.disconnect(deleteEvents: false);
    expect((await db.calendarConfig()).enabled, false);
    expect(revoked, true);
    expect(transport.events.length, 1);
    expect((await db.load()).shifts.length, 1);
  });

  test(
    'Reconectar reutiliza el calendario; no crea otro tras perder la respuesta',
    () async {
      final db = await database();
      final transport = CalendarTransport();
      addTearDown(transport.dispose);
      final sync = GoogleCalendarSync(db, apiFactory: (_, _) => transport);
      await sync.connect();
      await sync.connect();
      expect(transport.calendarCreates, 1);
      expect((await db.calendarConfig()).enabled, true);
      await db.configureCalendar(config.copy(enabled: false));
      await db.putIntegration('google/account', {'creating': true});
      await sync.connect();
      expect(transport.calendarCreates, 1);
      await db.configureCalendar(config.copy(enabled: false));
      transport.hasCalendar = false;
      await db.putIntegration('google/account', {'creating': true});
      await expectLater(sync.connect(), throwsA(isA<Rule>()));
      expect(transport.calendarCreates, 1);
    },
  );

  test('Desconectar eliminando preserva eventos ajenos incluso en el calendario Turnia', () async {
    final db = await database();
    await db.configureCalendar(config);
    final a = await db.load();
    await db.save(
      a,
      a.update([
        Shift(day: today, slot: const Slot(900, 1380), kind: Kind.extra),
      ]),
    );
    final transport = CalendarTransport();
    addTearDown(transport.dispose);
    final sync = GoogleCalendarSync(db, apiFactory: (_, _) => transport);
    await sync.drain(force: true);
    transport.events['personal'] = {
      'id': 'personal',
      'summary': 'Personal',
      'etag': 'keep',
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(integrationChannel, (_) async => null);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(integrationChannel, null),
    );
    await sync.disconnect(deleteEvents: true);
    expect(transport.events.keys, ['personal']);
    expect((await db.calendarConfig()).enabled, false);
    expect((await db.load()).shifts.length, 1);
  });

  test('Recurrencias sincronizadas se conservan al avanzar el horizonte y reflejan correcciones', () {
    final a = Agenda(automation: regular);
    final id = 'regular-${keyDate(monday)}';
    final future = plus(monday, 50);
    final projected = calendarProjection(a, config, future, tracked: {id});
    expect(projected.containsKey(id), true);
    expect(calendarProjection(a, config, future).containsKey(id), false);
    final changed = a.copy(
      automation: regular.copy(
        rules: [
          WorkRule(DateTime(2027), {1: const Slot(480, 960)}),
        ],
      ),
    );
    final corrected = calendarProjection(
      changed,
      config,
      future,
      tracked: {id},
    );
    expect(
      corrected[id]!['start']['dateTime'],
      isNot(projected[id]!['start']['dateTime']),
    );
    expect(
      calendarProjection(a, config.copy(categories: {}), future, tracked: {id}),
      isEmpty,
    );
  });
}
