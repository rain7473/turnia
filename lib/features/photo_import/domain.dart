import '../../core/agenda.dart';

/// Only reviewed rows are persisted. Raw OCR and photographs stay out of SQLite.
class ImportRow {
  final String id;
  DateTime? day;
  Slot? slot;
  Kind kind;
  bool selected, reviewed;
  String warning;
  ImportRow({
    this.day,
    this.slot,
    this.kind = Kind.extra,
    this.selected = false,
    this.reviewed = false,
    this.warning = '',
  }) : id = uid();

  Shift shift(Agenda a) {
    check(day != null && slot != null, 'Completa la fecha y el horario.');
    return Shift(
      id: id,
      day: day!,
      slot: slot!,
      kind: kind,
      rate: kind == Kind.extra ? a.prefs.rate : 0,
    );
  }
}

class ImportAlias {
  final Kind kind;
  final Slot slot;
  const ImportAlias(this.kind, this.slot);
  Json toJson() => {'kind': kind.name, ...slot.toJson()};
  factory ImportAlias.read(Json j) =>
      ImportAlias(Kind.values.byName(j['kind']), Slot.read(j));
}

/// Conservative line parser. It deliberately never infers column alignment,
/// missing hours, or institution-specific abbreviations.
List<ImportRow> parseSchedule(
  String text,
  DateTime period,
  Map<String, ImportAlias> aliases,
) {
  final result = <ImportRow>[];
  for (final raw in text.split('\n').where((s) => s.trim().isNotEmpty)) {
    final line = raw.trim().toUpperCase();
    DateTime? day;
    var remaining = line;
    final full = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?=\s|[|;]|$)')
        .firstMatch(line);
    final short = RegExp(
      r'^(\d{1,2})(?:[/.-](\d{1,2})(?:[/.-](\d{4}))?)?(?=\s|[|;]|$)',
    ).firstMatch(line);
    final match = full ?? short;
    if (match != null) {
      final y = full != null
          ? int.parse(full[1]!)
          : int.tryParse(short![3] ?? '') ?? period.year;
      final m = full != null
          ? int.parse(full[2]!)
          : int.tryParse(short![2] ?? '') ?? period.month;
      final d = int.parse(full != null ? full[3]! : short![1]!);
      final candidate = DateTime(y, m, d);
      if (candidate.year == y &&
          candidate.month == m &&
          candidate.day == d &&
          y >= 1900 &&
          y <= 2200) {
        day = candidate;
      }
      remaining = line.substring(match.end).trim();
    }
    final hours = RegExp(r'(?<!\d)([01]?\d|2[0-3]):([0-5]\d)(?!\d)')
        .allMatches(remaining)
        .toList();
    final codes = aliases.entries
        .where((a) => remaining == a.key.toUpperCase())
        .toList();
    Slot? slot;
    var kind = Kind.extra;
    if (hours.length == 2 &&
        RegExp(r'^\s*\d{1,2}:\d{2}\s*[-–—aA]\s*\d{1,2}:\d{2}\s*$')
            .hasMatch(remaining)) {
      int minute(RegExpMatch m) => int.parse(m[1]!) * 60 + int.parse(m[2]!);
      final value = Slot(minute(hours[0]), minute(hours[1]));
      if (value.start != value.end) slot = value;
    } else if (codes.length == 1) {
      slot = codes.single.value.slot;
      kind = codes.single.value.kind;
    }
    result.add(
      ImportRow(
        day: day,
        slot: slot,
        kind: kind,
        warning: day == null || slot == null
            ? 'Lectura incierta: completa los datos manualmente. No se dedujeron columnas.'
            : 'Comprueba fecha, horario y tipo con la fotografía.',
      ),
    );
  }
  return result;
}

bool sameImportShift(Shift a, Shift b) =>
    a.active &&
    a.day == b.day &&
    a.kind == b.kind &&
    a.slot.start == b.slot.start &&
    a.slot.end == b.slot.end;

List<String> importWarnings(Agenda a, List<ImportRow> rows, ImportRow row) {
  if (row.day == null || row.slot == null) return ['Faltan datos'];
  final shift = row.shift(a);
  final existing = a.between(plus(shift.day, -1), plus(shift.day, 2));
  final peers = rows
      .where((r) => r != row && r.selected && r.day != null && r.slot != null)
      .map((r) => r.shift(a));
  final other = [...existing, ...peers];
  return [
    if (other.any((s) => sameImportShift(s, shift)))
      'Duplicado: ya existe esta jornada',
    if (other.any(
      (s) =>
          s.active &&
          !sameImportShift(s, shift) &&
          s.start.isBefore(shift.end) &&
          s.end.isAfter(shift.start),
    ))
      'Conflicto de horario: corrige o desmarca este registro',
    if (a.automation.offLabel(shift.day) != null)
      '${a.automation.offLabel(shift.day)}${shift.kind == Kind.normal ? ': no admite jornada normal' : ': adicional permitido'}',
    if (shift.extra &&
        other.any(
          (s) => s.active && s.kind == Kind.normal && s.day == shift.day,
        ))
      'Posible doblaje',
  ];
}

Agenda applyImport(Agenda a, List<ImportRow> rows, {bool confirmed = false}) {
  final selected = rows.where((r) => r.selected).toList();
  check(selected.isNotEmpty, 'Selecciona al menos un registro.');
  check(
    selected.every((r) => r.reviewed),
    'Revisa y confirma cada registro seleccionado.',
  );
  final shifts = <Shift>[];
  for (final row in selected) {
    final s = row.shift(a);
    final existing = a.between(plus(s.day, -1), plus(s.day, 2));
    check(
      ![...existing, ...shifts].any((v) => sameImportShift(v, s)),
      'Hay jornadas duplicadas. Desmárcalas antes de importar.',
    );
    shifts.add(s);
  }
  return a.update(
    shifts,
    reason: 'Importación de horario revisada',
    confirmed: confirmed,
  );
}
