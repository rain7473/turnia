import '../../core/domain.dart';
import '../shifts/domain.dart';

Map<DateTime, String> panamaHolidays(int y) {
  final a = y % 19,
      b = y ~/ 100,
      c = y % 100,
      d = b ~/ 4,
      e = b % 4,
      f = (b + 8) ~/ 25,
      g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30,
      i = c ~/ 4,
      k = c % 4,
      l = (32 + 2 * e + 2 * i - h - k) % 7,
      m = (a + 11 * h + 22 * l) ~/ 451;
  final n = h + l - 7 * m + 114;
  final easter = DateTime(y, n ~/ 31, n % 31 + 1);
  final days = <DateTime, String>{
    DateTime(y, 1, 1): 'Año Nuevo',
    DateTime(y, 1, 9): 'Día de los Mártires',
    plus(easter, -47): 'Martes de Carnaval',
    plus(easter, -2): 'Viernes Santo',
    DateTime(y, 5, 1): 'Día del Trabajo',
    DateTime(y, 11, 3): 'Separación de Panamá',
    DateTime(y, 11, 5): 'Consolidación de la separación',
    DateTime(y, 11, 10): 'Primer Grito de Independencia',
    DateTime(y, 11, 28): 'Independencia de España',
    DateTime(y, 12, 8): 'Día de las Madres',
    if (y >= 2022) DateTime(y, 12, 20): 'Duelo nacional',
    DateTime(y, 12, 25): 'Navidad',
    if (y >= 2019 && (y - 2019) % 5 == 0)
      DateTime(y, 7, 1): 'Toma de posesión presidencial',
  };
  for (final entry in days.entries.toList()) {
    if (entry.key.weekday == 7) {
      days[plus(entry.key, 1)] = 'Descanso compensatorio · ${entry.value}';
    }
  }
  return days;
}

class WorkRule {
  final DateTime from;
  final Map<int, Slot> days;
  final bool enabled, holidays;
  const WorkRule(
    this.from,
    this.days, {
    this.enabled = true,
    this.holidays = true,
  });
  Json toJson() => {
    'from': keyDate(from),
    'days': {for (final e in days.entries) '${e.key}': e.value.toJson()},
    'enabled': enabled,
    'holidays': holidays,
  };
  factory WorkRule.read(Json j) => WorkRule(
    parseDay(j['from']),
    {
      for (final e in (j['days'] as Map).entries)
        int.parse(e.key): Slot.read(e.value),
    },
    enabled: j['enabled'],
    holidays: j['holidays'],
  );
}

class WorkException {
  final DateTime day;
  // personal, institutional, working, skipped (individual recurrence removal).
  final String type, note;
  final Slot? slot;
  const WorkException(this.day, this.type, this.note, {this.slot});
  bool get off => type != 'working';
  Json toJson() => {
    'day': keyDate(day),
    'type': type,
    'note': note,
    'slot': slot?.toJson(),
  };
  factory WorkException.read(Json j) => WorkException(
    parseDay(j['day']),
    j['type'],
    j['note'],
    slot: j['slot'] == null ? null : Slot.read(j['slot']),
  );
}

class Automation {
  final bool completed, autoComplete;
  final String name, surname, profession, country;
  final DateTime? autoFrom;
  final List<WorkRule> rules;
  final List<WorkException> exceptions;
  final Set<String> manualPending;
  const Automation({
    this.completed = false,
    this.autoComplete = false,
    this.name = '',
    this.surname = '',
    this.profession = '',
    this.country = 'Panamá',
    this.autoFrom,
    this.rules = const [],
    this.exceptions = const [],
    this.manualPending = const {},
  });
  WorkRule? rule(DateTime d) {
    final list = rules.where((r) => !r.from.isAfter(date(d))).toList()
      ..sort((a, b) => a.from.compareTo(b.from));
    return list.lastOrNull;
  }

  WorkException? exception(DateTime d) =>
      exceptions.where((e) => e.day == date(d)).lastOrNull;
  String? offLabel(DateTime d) {
    final ex = exception(d);
    if (ex?.type == 'skipped') return null;
    if (ex != null) {
      return ex.off
          ? '${ex.type == 'institutional' ? 'Institucional' : 'Personal'} · ${ex.note}'
          : null;
    }
    final r = rule(d);
    if (r == null || !r.enabled) return null;
    final holiday = r.holidays ? panamaHolidays(d.year)[date(d)] : null;
    return holiday ?? (!r.days.containsKey(d.weekday) ? 'Día libre' : null);
  }

  Slot? regular(DateTime d) {
    if (offLabel(d) != null || exception(d)?.type == 'skipped') return null;
    final ex = exception(d);
    if (ex?.slot != null) return ex!.slot;
    final r = rule(d);
    return r != null && r.enabled ? r.days[d.weekday] : null;
  }

  Automation copy({
    bool? completed,
    bool? autoComplete,
    String? name,
    String? surname,
    String? profession,
    String? country,
    DateTime? autoFrom,
    List<WorkRule>? rules,
    List<WorkException>? exceptions,
    Set<String>? manualPending,
  }) => Automation(
    completed: completed ?? this.completed,
    autoComplete: autoComplete ?? this.autoComplete,
    name: name ?? this.name,
    surname: surname ?? this.surname,
    profession: profession ?? this.profession,
    country: country ?? this.country,
    autoFrom: autoFrom ?? this.autoFrom,
    rules: rules ?? this.rules,
    exceptions: exceptions ?? this.exceptions,
    manualPending: manualPending ?? this.manualPending,
  );
  void validate() {
    check(
      name.length <= 100 &&
          surname.length <= 100 &&
          profession.length <= 150 &&
          country.isNotEmpty,
      'Revisa el perfil.',
    );
    check(
      rules.map((r) => r.from).toSet().length == rules.length,
      'Fechas de horario duplicadas.',
    );
    for (final r in rules) {
      check(
        r.days.keys.every((d) => d >= 1 && d <= 7),
        'Día semanal inválido.',
      );
      for (final s in r.days.values) {
        s.validate();
      }
    }
    for (final e in exceptions) {
      check(
        ['personal', 'institutional', 'working', 'skipped'].contains(e.type),
        'Excepción inválida.',
      );
      e.slot?.validate();
    }
  }

  Json toJson() => {
    'completed': completed,
    'autoComplete': autoComplete,
    'name': name,
    'surname': surname,
    'profession': profession,
    'country': country,
    'autoFrom': autoFrom?.toIso8601String(),
    'rules': rules.map((e) => e.toJson()).toList(),
    'exceptions': exceptions.map((e) => e.toJson()).toList(),
    'manualPending': manualPending.toList(),
    'googleCalendar': 'unavailable',
  };
  factory Automation.read(Json? j) =>
      j == null
            ? const Automation()
            : Automation(
                completed: j['completed'],
                autoComplete: j['autoComplete'],
                name: j['name'],
                surname: j['surname'],
                profession: j['profession'],
                country: j['country'],
                autoFrom: j['autoFrom'] == null
                    ? null
                    : DateTime.parse(j['autoFrom']),
                rules: [for (final r in j['rules']) WorkRule.read(r)],
                exceptions: [
                  for (final e in j['exceptions']) WorkException.read(e),
                ],
                manualPending: Set<String>.from(j['manualPending']),
              )
        ..validate();
}
