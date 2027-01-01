import 'dart:convert';
import 'dart:math';

import '../../core/agenda.dart';
import '../../data/database.dart';
import 'domain.dart';

const integrationSchema = [
  'CREATE TABLE integraciones (id TEXT PRIMARY KEY, payload TEXT NOT NULL)',
  '''CREATE TABLE calendar_events (
    account TEXT NOT NULL, calendar TEXT NOT NULL, local TEXT NOT NULL,
    remote TEXT NOT NULL DEFAULT '', generation INTEGER NOT NULL DEFAULT 0,
    etag TEXT NOT NULL DEFAULT '', desired TEXT, sent TEXT,
    status TEXT NOT NULL DEFAULT 'pending', attempts INTEGER NOT NULL DEFAULT 0,
    retry INTEGER NOT NULL DEFAULT 0, error TEXT NOT NULL DEFAULT '',
    PRIMARY KEY(account,calendar,local))''',
  'CREATE TABLE calendar_lock (id INTEGER PRIMARY KEY CHECK(id=1), owner TEXT NOT NULL, expires INTEGER NOT NULL)',
];

extension IntegrationStore on TurniaDb {
  Future<Json?> integration(String id) async {
    final rows = await customSelect(
      'SELECT payload FROM integraciones WHERE id=?',
      variables: [variable(id)],
    ).get();
    return rows.isEmpty
        ? null
        : jsonDecode(rows.single.data['payload'] as String) as Json;
  }

  Future<void> putIntegration(String id, Json value) => customStatement(
    'INSERT OR REPLACE INTO integraciones(id,payload) VALUES(?,?)',
    [id, jsonEncode(value)],
  );
  Future<CalendarConfig> calendarConfig() async =>
      CalendarConfig.read(await integration('calendar'));

  Future<void> configureCalendar(CalendarConfig value) => transaction(() async {
    value.validate();
    await putIntegration('calendar', value.toJson());
    await queueCalendar(await load());
  });

  /// Called in the same transaction as local changes. Network never participates.
  Future<void> queueCalendar(Agenda agenda, {DateTime? now}) async {
    final config = await calendarConfig();
    if (!config.enabled) return;
    final rows = await calendarRows(config);
    final prior = {for (final row in rows) row['local'] as String: row};
    final wanted = calendarProjection(
      agenda,
      config,
      now ?? DateTime.now(),
      tracked: prior.keys.toSet(),
    );
    for (final id in {...prior.keys, ...wanted.keys}) {
      final old = prior[id];
      final desired = wanted[id] == null ? null : jsonEncode(wanted[id]);
      if (old != null && old['desired'] == desired) continue;
      await customStatement(
        '''INSERT INTO calendar_events(account,calendar,local,desired) VALUES(?,?,?,?)
        ON CONFLICT(account,calendar,local) DO UPDATE SET desired=excluded.desired,
        status=CASE WHEN calendar_events.status='conflict' THEN 'conflict' ELSE 'pending' END,
        attempts=0,retry=0,error=CASE WHEN calendar_events.status='conflict' THEN calendar_events.error ELSE '' END''',
        [config.account, config.calendar, id, desired],
      );
    }
  }

  Future<List<Json>> calendarRows(CalendarConfig c) async =>
      (await customSelect(
        'SELECT * FROM calendar_events WHERE account=? AND calendar=? ORDER BY local',
        variables: [variable(c.account), variable(c.calendar)],
      ).get()).map((r) => r.data).toList();

  Future<void> eventFailure(
    Json row,
    String message, {
    bool conflict = false,
  }) async {
    final attempts = (row['attempts'] as int) + 1;
    final delay = min(21600, 30 * pow(2, min(attempts, 10)).toInt());
    await customStatement(
      '''UPDATE calendar_events SET status=?,error=?,attempts=?,retry=?
      WHERE account=? AND calendar=? AND local=? AND desired IS ?''',
      [
        conflict ? 'conflict' : 'pending',
        message,
        attempts,
        DateTime.now().millisecondsSinceEpoch + delay * 1000,
        row['account'],
        row['calendar'],
        row['local'],
        row['desired'],
      ],
    );
  }

  Future<void> acknowledgeEvent(Json row, String remote, String etag) =>
      customStatement(
        '''UPDATE calendar_events SET remote=?,etag=?,sent=?,generation=?,
    status=CASE WHEN desired IS ? THEN 'synced' ELSE 'pending' END,error='',attempts=0,retry=0
    WHERE account=? AND calendar=? AND local=?''',
        [
          remote,
          etag,
          row['desired'],
          (row['generation'] as int) + (remote.isEmpty ? 1 : 0),
          row['desired'],
          row['account'],
          row['calendar'],
          row['local'],
        ],
      );

  Future<bool> acquireCalendarLock(String owner) => transaction(() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await customStatement('INSERT OR IGNORE INTO calendar_lock VALUES(1,?,0)', [
      owner,
    ]);
    await customStatement(
      'UPDATE calendar_lock SET owner=?,expires=? WHERE id=1 AND (expires<? OR owner=?)',
      [owner, now + 90000, now, owner],
    );
    final row = (await customSelect(
      'SELECT owner FROM calendar_lock WHERE id=1',
    ).get()).single;
    return row.data['owner'] == owner;
  });
  Future<void> releaseCalendarLock(String owner) =>
      customStatement('DELETE FROM calendar_lock WHERE owner=?', [owner]);
}
