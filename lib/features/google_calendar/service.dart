import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../../core/agenda.dart';
import '../../data/database.dart';
import 'domain.dart';
import 'store.dart';

const integrationChannel = MethodChannel('turnia/integrations');
const calendarMarker = 'Turnia / dev.turnia.turnia / v1';

class CalendarHttpFailure implements Exception {
  final int status;
  const CalendarHttpFailure(this.status);
  @override
  String toString() => switch (status) {
    401 => 'La autorización expiró. Vuelve a conectar Google Calendar.',
    403 => 'Google rechazó los permisos o la cuota. Revisa la configuración de Google Cloud.',
    429 => 'Google limitó las solicitudes. Se reintentará más tarde.',
    _ =>
      'Google Calendar respondió con el error $status. La operación sigue pendiente.',
  };
}

String calendarError(Object e) => e is Rule
    ? e.message
    : e is CalendarHttpFailure
    ? e.toString()
    : e is PlatformException
    ? (e.message ?? 'No se pudo autorizar Google Calendar.')
    : 'Sin conexión con Google Calendar. Tus datos locales están guardados; se reintentará.';

class CalendarApi {
  CalendarApi(this.email, {this.interactive = false});
  final String email;
  final bool interactive;
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20);
  String? token;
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
    token ??= await integrationChannel.invokeMethod<String>('authorize', {
      'email': email,
      'interactive': interactive,
    });
    check(
      token != null && token!.isNotEmpty,
      'Google no devolvió autorización.',
    );
    final uri = Uri.parse(
      'https://www.googleapis.com${userInfo ? '/oauth2/v3/userinfo' : '/calendar/v3$path'}',
    ).replace(queryParameters: query);
    final request = await client
        .openUrl(method, uri)
        .timeout(const Duration(seconds: 20));
    request.followRedirects = false;
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    if (etag != null && etag.isNotEmpty) {
      request.headers.set(HttpHeaders.ifMatchHeader, etag);
    }
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }
    final response = await request.close().timeout(const Duration(seconds: 20));
    final data = await utf8.decoder
        .bind(response)
        .join()
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 401 && retryAuth) {
      await integrationChannel.invokeMethod<void>('clearToken', {
        'token': token,
      });
      token = null;
      return this.request(
        method,
        path,
        body: body,
        etag: etag,
        query: query,
        missing: missing,
        retryAuth: false,
        userInfo: userInfo,
      );
    }
    if (missing && (response.statusCode == 404 || response.statusCode == 410)) {
      return null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CalendarHttpFailure(response.statusCode);
    }
    return data.isEmpty ? <String, dynamic>{} : jsonDecode(data) as Json;
  }

  void close() => client.close(force: true);
}

String _calendarPath(CalendarConfig c) =>
    '/calendars/${Uri.encodeComponent(c.calendar)}';
String _eventsPath(CalendarConfig c) => '${_calendarPath(c)}/events';
bool _owned(Json remote, String local) =>
    remote['extendedProperties']?['private']?['turnia'] == 'v1' &&
    remote['extendedProperties']?['private']?['local'] == local;

class GoogleCalendarSync {
  GoogleCalendarSync(this.db, {this.apiFactory});
  final TurniaDb db;
  final CalendarApi Function(String email, bool interactive)? apiFactory;
  CalendarApi _api(String email, {bool interactive = false}) =>
      apiFactory?.call(email, interactive) ??
      CalendarApi(email, interactive: interactive);

  Timer _keepLease(String owner) =>
      Timer.periodic(const Duration(seconds: 20), (_) {
        unawaited(
          db
              .acquireCalendarLock(owner)
              .then<void>((_) {})
              .catchError((Object _) {}),
        );
      });

  Future<void> _networkFailure(CalendarConfig c) async {
    final key = 'calendar_retry/${c.account}';
    final previous = await db.integration(key);
    final attempts = ((previous?['attempts'] as int?) ?? 0) + 1;
    final exponent = attempts > 10 ? 10 : attempts;
    final seconds = (30 * (1 << exponent)).clamp(30, 21600);
    await db.putIntegration(key, {
      'attempts': attempts,
      'at': DateTime.now().millisecondsSinceEpoch + seconds * 1000,
    });
  }

  Future<void> connect() async {
    final owner = uid();
    check(
      await db.acquireCalendarLock(owner),
      'Hay una sincronización en curso. Espera unos segundos.',
    );
    final lease = _keepLease(owner);
    final before = await db.calendarConfig();
    final api = _api(before.enabled ? before.email : '', interactive: true);
    try {
      final identity = (await api.request('GET', '', userInfo: true))!;
      final email = identity['email'] as String?,
          account = identity['sub'] as String?;
      check(
        email != null && account != null && identity['email_verified'] == true,
        'Google no devolvió una cuenta verificada.',
      );
      check(
        !before.enabled || before.account == account,
        'Desconecta la cuenta actual antes de conectar otra.',
      );
      final registry = await db.integration('google/$account');
      var calendar = registry?['calendar'] as String? ?? '';
      if (calendar.isNotEmpty) {
        final remote = await api.request(
          'GET',
          '/calendars/${Uri.encodeComponent(calendar)}',
          missing: true,
        );
        check(
          remote != null && remote['description'] == calendarMarker,
          'El calendario vinculado fue eliminado o cambió de identidad. No se creará otro automáticamente.',
        );
      } else {
        final matches = <Json>[];
        String? page;
        do {
          final list = (await api.request(
            'GET',
            '/users/me/calendarList',
            query: {'maxResults': '250', 'pageToken': ?page},
          ))!;
          matches.addAll(
            (list['items'] as List? ?? []).cast<Json>().where(
              (c) =>
                  c['description'] == calendarMarker &&
                  c['accessRole'] == 'owner',
            ),
          );
          page = list['nextPageToken'] as String?;
        } while (page != null);
        check(
          matches.length <= 1,
          'Hay varios calendarios de Turnia. Resuelve la duplicación en Google antes de conectar.',
        );
        if (matches.isNotEmpty) {
          calendar = matches.single['id'] as String;
        } else {
          check(
            registry?['creating'] != true,
            'No se pudo confirmar la creación anterior del calendario. Reintenta más tarde; no se creará un duplicado.',
          );
          // Persist before POST: a lost response must never cause blind creation.
          await db.putIntegration('google/$account', {'creating': true});
          try {
            final created = (await api.request(
              'POST',
              '/calendars',
              body: {
                'summary': 'Turnia',
                'description': calendarMarker,
                'timeZone': before.zone,
              },
            ))!;
            calendar = created['id'] as String;
          } on CalendarHttpFailure catch (e) {
            if (e.status >= 400 && e.status < 500 && e.status != 408) {
              // A definite rejection did not create a calendar. An ambiguous
              // network/5xx response keeps the marker for discovery on retry.
              await db.putIntegration('google/$account', {'creating': false});
            }
            rethrow;
          }
        }
        await db.putIntegration('google/$account', {'calendar': calendar});
      }
      await db.configureCalendar(
        before.copy(
          email: email!,
          account: account!,
          calendar: calendar,
          enabled: true,
          error: '',
          clearLastSync: before.account != account,
        ),
      );
    } finally {
      lease.cancel();
      api.close();
      await db.releaseCalendarLock(owner);
    }
    await drain(force: true);
  }

  Future<void> drain({bool force = false}) async {
    final c = await db.calendarConfig();
    if (!c.enabled) return;
    final retry = await db.integration('calendar_retry/${c.account}');
    if (!force &&
        ((retry?['at'] as int?) ?? 0) > DateTime.now().millisecondsSinceEpoch) {
      return;
    }
    final owner = uid();
    if (!await db.acquireCalendarLock(owner)) return;
    final lease = _keepLease(owner);
    final api = _api(c.email);
    try {
      await db.transaction(() async => db.queueCalendar(await db.load()));
      final calendar = await api.request('GET', _calendarPath(c));
      check(
        calendar?['description'] == calendarMarker,
        'El calendario remoto cambió de identidad. No se modificarán sus eventos.',
      );
      final rows = await db.calendarRows(c);
      var failed = false;
      for (final row in rows.where(
        (r) => r['status'] != 'synced' && r['status'] != 'conflict',
      )) {
        if (!force &&
            (row['retry'] as int) > DateTime.now().millisecondsSinceEpoch) {
          failed = true;
          continue;
        }
        if (!await db.acquireCalendarLock(owner)) return;
        try {
          await _send(api, c, row);
        } catch (e) {
          failed = true;
          final conflict =
              e is Rule ||
              (e is CalendarHttpFailure &&
                  (e.status == 409 || e.status == 412));
          await db.eventFailure(row, calendarError(e), conflict: conflict);
          if (!conflict) {
            await _networkFailure(c);
            final current = await db.calendarConfig();
            await db.putIntegration(
              'calendar',
              current.copy(error: calendarError(e)).toJson(),
            );
            return;
          }
        }
      }
      final current = await db.calendarConfig();
      final remaining = await db.calendarRows(current);
      final complete =
          !failed && remaining.every((r) => r['status'] == 'synced');
      await db.putIntegration('calendar_retry/${c.account}', {
        'attempts': 0,
        'at': 0,
      });
      await db.putIntegration(
        'calendar',
        current
            .copy(
              error: complete ? '' : 'Hay operaciones pendientes o conflictos. Revisa los registros.',
              lastSync: complete ? DateTime.now().toUtc() : null,
            )
            .toJson(),
      );
    } catch (e) {
      await _networkFailure(c);
      final current = await db.calendarConfig();
      await db.putIntegration(
        'calendar',
        current.copy(error: calendarError(e)).toJson(),
      );
    } finally {
      lease.cancel();
      api.close();
      await db.releaseCalendarLock(owner);
    }
  }

  Future<void> _send(CalendarApi api, CalendarConfig c, Json row) async {
    final desired = row['desired'] as String?;
    final local = row['local'] as String;
    final oldId = row['remote'] as String;
    final remoteId = oldId.isEmpty
        ? remoteEventId(c.account, '$local/${row['generation']}')
        : oldId;
    final path = '${_eventsPath(c)}/${Uri.encodeComponent(remoteId)}';
    final remote = await api.request('GET', path, missing: true);
    if (remote != null && remote['status'] != 'cancelled') {
      check(
        _owned(remote, local),
        'El evento remoto no pertenece a Turnia. No se modificará.',
      );
      if (desired != null &&
          remote['extendedProperties']?['private']?['digest'] ==
              eventDigest(jsonDecode(desired)) &&
          _matches(remote, jsonDecode(desired) as Json)) {
        await db.acknowledgeEvent(row, remoteId, remote['etag'] as String);
        return;
      }
      if ((row['etag'] as String).isNotEmpty) {
        check(
          row['etag'] == remote['etag'],
          'El evento $local cambió en Google Calendar. Confirma cómo resolverlo.',
        );
      } else {
        final same =
            desired != null &&
            remote['extendedProperties']?['private']?['digest'] ==
                eventDigest(jsonDecode(desired)) &&
            _matches(remote, jsonDecode(desired) as Json);
        check(
          same,
          'Existe un evento remoto sin confirmación local. Revisa el conflicto antes de modificarlo.',
        );
      }
    } else if (oldId.isNotEmpty && desired != null) {
      throw Rule(
        'El evento $local fue eliminado en Google Calendar. Confirma si deseas recrearlo.',
      );
    }
    if (desired == null) {
      if (remote != null && remote['status'] != 'cancelled') {
        await api.request('DELETE', path, etag: remote['etag'] as String);
      }
      await db.acknowledgeEvent(row, '', '');
      return;
    }
    final payload = jsonDecode(desired) as Json;
    final body = <String, dynamic>{
      ...payload,
      'extendedProperties': {
        'private': {
          'turnia': 'v1',
          'local': local,
          'digest': eventDigest(payload),
        },
      },
    };
    Json updated;
    if (remote != null && remote['status'] != 'cancelled') {
      if (row['etag'] == '' && _matches(remote, payload)) {
        updated = remote;
      } else {
        updated = (await api.request(
          'PATCH',
          path,
          body: body,
          etag: remote['etag'] as String,
        ))!;
      }
    } else {
      updated = (await api.request(
        'POST',
        _eventsPath(c),
        body: {'id': remoteId, ...body},
      ))!;
    }
    await db.acknowledgeEvent(
      row,
      updated['id'] as String,
      updated['etag'] as String,
    );
  }

  /// Explicit per-record resolution, always after a UI confirmation. A subsequent
  /// remote edit still fails If-Match rather than being overwritten.
  Future<void> useLocal(Json row) async {
    final owner = uid();
    check(
      await db.acquireCalendarLock(owner),
      'Hay una sincronización en curso.',
    );
    final lease = _keepLease(owner);
    final c = await db.calendarConfig();
    final api = _api(c.email, interactive: true);
    try {
      check(
        c.enabled &&
            c.account == row['account'] &&
            c.calendar == row['calendar'],
        'La cuenta cambió.',
      );
      final id = row['remote'] == ''
          ? remoteEventId(c.account, '${row['local']}/${row['generation']}')
          : row['remote'] as String;
      final remote = await api.request(
        'GET',
        '${_eventsPath(c)}/${Uri.encodeComponent(id)}',
        missing: true,
      );
      check(
        remote == null ||
            remote['status'] == 'cancelled' ||
            _owned(remote, row['local'] as String),
        'Ese evento no pertenece a Turnia.',
      );
      final absent = remote == null || remote['status'] == 'cancelled';
      await db.customStatement(
        '''UPDATE calendar_events SET remote=?,etag=?,generation=?,status='pending',retry=0,error=''
        WHERE account=? AND calendar=? AND local=? AND status='conflict' ''',
        [
          absent ? '' : id,
          absent ? '' : remote['etag'],
          (row['generation'] as int) + (absent ? 1 : 0),
          c.account,
          c.calendar,
          row['local'],
        ],
      );
    } finally {
      lease.cancel();
      api.close();
      await db.releaseCalendarLock(owner);
    }
    await drain(force: true);
  }

  Future<void> disconnect({required bool deleteEvents}) async {
    final owner = uid();
    check(
      await db.acquireCalendarLock(owner),
      'Hay una sincronización en curso. Espera a que termine.',
    );
    final lease = _keepLease(owner);
    final c = await db.calendarConfig();
    final api = _api(c.email, interactive: true);
    try {
      if (deleteEvents) {
        // Include crash-orphaned events, paginate, and never delete the calendar.
        final events = <Json>[];
        String? page;
        do {
          final list = (await api.request(
            'GET',
            _eventsPath(c),
            query: {
              'privateExtendedProperty': 'turnia=v1',
              'maxResults': '250',
              'pageToken': ?page,
            },
          ))!;
          events.addAll((list['items'] as List? ?? []).cast<Json>());
          page = list['nextPageToken'] as String?;
        } while (page != null);
        final tracked = {
          for (final r in await db.calendarRows(c)) r['remote']: r,
        };
        var hasConflict = false;
        for (final event in events) {
          final row = tracked[event['id']];
          if (row != null &&
              row['etag'] != '' &&
              row['etag'] != event['etag']) {
            hasConflict = true;
            await db.eventFailure(
              row,
              'Este evento cambió en Google. Resuelve el conflicto antes de eliminarlo.',
              conflict: true,
            );
          }
        }
        check(
          !hasConflict,
          'Hay eventos modificados externamente. Resuelve los conflictos o desconecta conservando los eventos.',
        );
        for (final event in events) {
          check(
            await db.acquireCalendarLock(owner),
            'La sincronización cambió. Reintenta la desconexión.',
          );
          final local =
              event['extendedProperties']?['private']?['local'] as String?;
          if (local == null || !_owned(event, local)) continue;
          final row = tracked[event['id']];
          check(
            row == null || row['etag'] == '' || row['etag'] == event['etag'],
            'Hay eventos modificados externamente. Resuelve los conflictos o desconecta conservando los eventos.',
          );
          await api.request(
            'DELETE',
            '${_eventsPath(c)}/${Uri.encodeComponent(event['id'] as String)}',
            etag: event['etag'] as String,
            missing: true,
          );
          if (row != null) {
            await db.acknowledgeEvent({...row, 'desired': null}, '', '');
          }
        }
      }
      await db.putIntegration(
        'calendar',
        c.copy(enabled: false, error: '').toJson(),
      );
      await integrationChannel.invokeMethod<void>('revoke', {'email': c.email});
    } finally {
      lease.cancel();
      api.close();
      await db.releaseCalendarLock(owner);
    }
  }
}

bool _matches(Json remote, Json desired) {
  if (remote['summary'] != desired['summary']) return false;
  for (final edge in ['start', 'end']) {
    final r = remote[edge] as Map?, d = desired[edge] as Map;
    if (r == null) return false;
    if (d['date'] != null) {
      if (r['date'] != d['date']) return false;
    } else if (r['dateTime'] == null ||
        DateTime.parse(r['dateTime'] as String).toUtc() !=
            DateTime.parse(d['dateTime'] as String).toUtc() ||
        r['timeZone'] != d['timeZone']) {
      return false;
    }
  }
  return true;
}
