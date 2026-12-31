import '../../core/domain.dart';
import '../shifts/domain.dart';

class PatternDay {
  final int index;
  final Kind kind;
  final Slot slot;
  const PatternDay(this.index, this.kind, this.slot);
  Json toJson() => {'index': index, 'kind': kind.name, ...slot.toJson()};
  factory PatternDay.read(Json j) {
    final p = PatternDay(
      j['index'],
      Kind.values.byName(j['kind']),
      Slot.read(j),
    );
    check(
      p.index >= 0 && p.index < 7 && p.kind.work,
      'Día de plantilla inválido.',
    );
    return p;
  }
}

class WeekPlan {
  final String name;
  final List<PatternDay> days;
  const WeekPlan(this.name, this.days);
  int get minutes => days.total((p) => p.slot.minutes);
  List<Shift> apply(DateTime start, int rate) => [
    for (final p in days)
      Shift(
        day: plus(monday(start), p.index),
        kind: p.kind,
        slot: p.slot,
        rate: p.kind == Kind.extra ? rate : 0,
      ),
  ];
  factory WeekPlan.copy(DateTime week, Iterable<Shift> shifts) => WeekPlan('', [
    for (final s in shifts)
      if (s.active && s.kind.work && monday(s.day) == monday(week))
        PatternDay(s.day.weekday - 1, s.kind, s.slot),
  ]);
  void validate() {
    check(
      name.trim().isNotEmpty && days.isNotEmpty,
      'Indica el nombre y selecciona al menos un horario.',
    );
    for (final p in days) {
      p.slot.validate();
    }
    checkSchedule(apply(DateTime(2026, 1, 5), 0));
  }

  Json toJson() => {'name': name, 'days': days};
  factory WeekPlan.read(Json j) =>
      WeekPlan(j['name'], [for (final p in j['days']) PatternDay.read(p)])
        ..validate();
}
