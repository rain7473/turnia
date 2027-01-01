import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/agenda.dart';

const calendarCategories = {
  'normal': 'Jornadas normales',
  'extra': 'Turnos adicionales',
  'double': 'Doblajes',
  'off': 'Días libres',
  'holiday': 'Feriados',
  'vacation': 'Vacaciones',
};
String eventDigest(Object payload) =>
    sha256.convert(utf8.encode(jsonEncode(payload))).toString();
String remoteEventId(String account, String local) =>
    't${eventDigest('$account/$local')}';

class CalendarConfig {
  final String email, account, calendar, zone, error;
  final bool enabled;
  final int horizon;
  final Set<String> categories;
  final DateTime? lastSync;
  const CalendarConfig({
    this.email = '',
    this.account = '',
    this.calendar = '',
    this.zone = 'America/Panama',
    this.error = '',
    this.enabled = false,
    this.horizon = 90,
    this.categories = const {'normal', 'extra', 'double'},
    this.lastSync,
  });
  CalendarConfig copy({
    String? email,
    String? account,
    String? calendar,
    String? zone,
    String? error,
    bool? enabled,
    int? horizon,
    Set<String>? categories,
    DateTime? lastSync,
    bool clearLastSync = false,
  }) => CalendarConfig(
    email: email ?? this.email,
    account: account ?? this.account,
    calendar: calendar ?? this.calendar,
    zone: zone ?? this.zone,
    error: error ?? this.error,
    enabled: enabled ?? this.enabled,
    horizon: horizon ?? this.horizon,
    categories: categories ?? this.categories,
    lastSync: clearLastSync ? null : lastSync ?? this.lastSync,
  );
  void validate() {
    tzdata.initializeTimeZones();
    check(
      horizon >= 7 && horizon <= 366,
      'El horizonte debe estar entre 7 y 366 días.',
    );
    check(
      tz.timeZoneDatabase.locations.containsKey(zone),
      'Usa una zona horaria IANA válida.',
    );
    check(
      categories.every(calendarCategories.containsKey),
      'Categoría de calendario inválida.',
    );
    check(
      !enabled ||
          (email.isNotEmpty && account.isNotEmpty && calendar.isNotEmpty),
      'Conecta una cuenta y un calendario reales.',
    );
  }

  Json toJson() => {
    'email': email,
    'account': account,
    'calendar': calendar,
    'zone': zone,
    'error': error,
    'enabled': enabled,
    'horizon': horizon,
    'categories': categories.toList(),
    'lastSync': lastSync?.toIso8601String(),
  };
  factory CalendarConfig.read(Json? j) => j == null
      ? const CalendarConfig()
      : CalendarConfig(
          email: j['email'],
          account: j['account'],
          calendar: j['calendar'],
          zone: j['zone'],
          error: j['error'],
          enabled: j['enabled'],
          horizon: j['horizon'],
          categories: Set<String>.from(j['categories']),
          lastSync: j['lastSync'] == null
              ? null
              : DateTime.parse(j['lastSync']),
        );
}

/// Stable IDs represent individual recurrences; the horizon is bounded. Notes,
/// profile details, earnings and OCR text never leave the device.
Map<String, Json> calendarProjection(
  Agenda a,
  CalendarConfig c,
  DateTime now, {
  Set<String> tracked = const {},
}) {
  c.validate();
  final result = <String, Json>{};
  final from = plus(now, -1), until = plus(now, c.horizon);
  final location = tz.getLocation(c.zone);
  String instant(DateTime d, int minute, [int offset = 0]) => tz.TZDateTime(
    location,
    d.year,
    d.month,
    d.day + offset,
    minute ~/ 60,
    minute % 60,
  ).toUtc().toIso8601String();
  final days = <DateTime>{
    for (var d = from; d.isBefore(until); d = plus(d, 1)) d,
    for (final s in a.shifts) s.day,
    for (final id in tracked)
      if (id.startsWith('regular-') || id.startsWith('off-'))
        parseDay(id.substring(id.startsWith('regular-') ? 8 : 4)),
  }.toList()..sort();
  for (final d in days) {
    final day = a.onDay(d).where((s) => s.active).toList();
    final double = isDouble(day);
    for (final s in day) {
      if (s.id.startsWith('regular-') &&
          !a.shifts.any((v) => v.id == s.id) &&
          (d.isBefore(from) ? !tracked.contains(s.id) : !d.isBefore(until))) {
        continue;
      }
      final category = s.kind == Kind.normal || s.extra
          ? (double ? 'double' : s.kind.name)
          : s.kind.name;
      if (!c.categories.contains(category)) continue;
      result[s.id] = {
        'summary':
            '${double ? 'Doblaje · ' : ''}${calendarCategories[s.kind.name] ?? 'Jornada'}',
        'start': {'dateTime': instant(d, s.slot.start), 'timeZone': c.zone},
        'end': {
          'dateTime': instant(d, s.slot.end, s.slot.overnight ? 1 : 0),
          'timeZone': c.zone,
        },
      };
    }
    if (d.isBefore(from)
        ? !tracked.contains('off-${keyDate(d)}')
        : !d.isBefore(until)) {
      continue;
    }
    final label = a.automation.offLabel(d);
    if (label == null ||
        day.any((s) => s.kind == Kind.off || s.kind == Kind.vacation)) {
      continue;
    }
    final holiday =
        a.automation.exception(d)?.type == 'institutional' ||
        (a.automation.rule(d)?.holidays == true &&
            panamaHolidays(d.year).containsKey(d));
    if (!c.categories.contains(holiday ? 'holiday' : 'off')) continue;
    result['off-${keyDate(d)}'] = {
      'summary': holiday ? 'Feriado' : 'Día libre',
      'start': {'date': keyDate(d)},
      'end': {'date': keyDate(plus(d, 1))},
    };
  }
  return result;
}
