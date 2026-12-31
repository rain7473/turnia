import '../../core/domain.dart';

enum Kind {
  normal,
  extra,
  vacation,
  sick,
  off;

  bool get work => this == normal || this == extra;
}

enum Status { pending, done, cancelled }

class Slot {
  final int start, end;
  const Slot(this.start, this.end);
  bool get overnight => end < start;
  int get minutes => (end - start + 1440) % 1440;
  void validate() => check(
    start >= 0 && end >= 0 && start < 1440 && end < 1440 && start != end,
    'La entrada y la salida deben ser diferentes.',
  );
  Json toJson() => {'start': start, 'end': end};
  factory Slot.read(Json j) => Slot(j['start'], j['end'])..validate();
  DateTime at(DateTime d) =>
      DateTime(d.year, d.month, d.day, start ~/ 60, start % 60);
  DateTime until(DateTime d) => DateTime(
    d.year,
    d.month,
    d.day + (overnight ? 1 : 0),
    end ~/ 60,
    end % 60,
  );
}

class Shift {
  final String id, note;
  final DateTime day, created, updated;
  final Slot slot;
  final Kind kind;
  final Status status;
  final int rate;
  Shift({
    String? id,
    required this.day,
    required this.slot,
    required this.kind,
    this.status = Status.pending,
    this.note = '',
    this.rate = 0,
    DateTime? created,
    DateTime? updated,
  }) : id = id ?? uid(),
       created = created ?? DateTime.now().toUtc(),
       updated = updated ?? DateTime.now().toUtc();
  bool get extra => kind == Kind.extra;
  bool get active => status != Status.cancelled;
  DateTime get start => slot.at(day);
  DateTime get end => slot.until(day);
  int get minutes => active && kind.work ? slot.minutes : 0;
  Shift edit({
    DateTime? day,
    Slot? slot,
    Kind? kind,
    Status? status,
    String? note,
    int? rate,
  }) => Shift(
    id: id,
    created: created,
    day: day ?? this.day,
    slot: slot ?? this.slot,
    kind: kind ?? this.kind,
    status: status ?? this.status,
    note: note ?? this.note,
    rate: rate ?? this.rate,
  );
  void validate() {
    slot.validate();
    check(
      id.isNotEmpty &&
          day == date(day) &&
          day.year >= 1900 &&
          day.year <= 2200 &&
          rate >= 0 &&
          rate < 100000000000 &&
          (extra || rate == 0) &&
          note.length <= 2000,
      'Jornada inválida.',
    );
  }

  Json toJson() => {
    'id': id,
    'day': keyDate(day),
    'kind': kind.name,
    ...slot.toJson(),
    'status': status.name,
    'note': note,
    'rate': rate,
    'created': created.toIso8601String(),
    'updated': updated.toIso8601String(),
  };
  factory Shift.read(Json j) => Shift(
    id: j['id'] as String,
    day: parseDay(j['day']),
    kind: Kind.values.byName(j['kind']),
    slot: Slot.read(j),
    status: Status.values.byName(j['status']),
    note: j['note'],
    rate: j['rate'],
    created: DateTime.parse(j['created']),
    updated: DateTime.parse(j['updated']),
  )..validate();
}

bool isDouble(Iterable<Shift> day) =>
    day.any((s) => s.active && s.extra) &&
    day.any((s) => s.active && s.kind == Kind.normal);
void checkSchedule(Iterable<Shift> shifts) {
  final ordered = shifts.where((s) => s.active).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  for (var i = 1; i < ordered.length; i++) {
    final a = ordered[i - 1], b = ordered[i];
    check(
      !a.end.isAfter(b.start),
      'Conflicto de horarios el ${keyDate(b.day)}. Revisa también las jornadas nocturnas.',
    );
  }
}

class Change {
  final String id, reason;
  final Shift? before, after;
  final DateTime time;
  Change(this.before, this.after, this.reason, {String? id, DateTime? time})
    : id = id ?? uid(),
      time = time ?? DateTime.now().toUtc();
  String get shiftId => (before ?? after!).id;
  Json toJson() => {
    'id': id,
    'before': before?.toJson(),
    'after': after?.toJson(),
    'reason': reason,
    'time': time.toIso8601String(),
  };
  factory Change.read(Json j) {
    final c = Change(
      j['before'] == null ? null : Shift.read(j['before']),
      j['after'] == null ? null : Shift.read(j['after']),
      j['reason'],
      id: j['id'] as String,
      time: DateTime.parse(j['time']),
    );
    check(
      (c.before != null || c.after != null) &&
          (c.before == null || c.after == null || c.before!.id == c.after!.id),
      'Historial inválido.',
    );
    return c;
  }
}
