import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../core/agenda.dart';

abstract final class Backup {
  static String _digest(Object value) =>
      sha256.convert(utf8.encode(jsonEncode(value))).toString();
  static String encode(Agenda a) => jsonEncode({
    'app': 'Turnia',
    'version': 1,
    'data': a,
    'sha256': _digest(a),
  });
  static Agenda decode(String raw) {
    try {
      final j = jsonDecode(raw) as Json;
      check(
        j['app'] == 'Turnia' &&
            j['version'] == 1 &&
            j['sha256'] == _digest(j['data']),
        'Formato incorrecto o copia dañada.',
      );
      final a = Agenda.read(j['data']);
      final latest = <String, Shift?>{};
      for (final c in a.history) {
        check(
          jsonEncode(latest[c.shiftId]) == jsonEncode(c.before),
          'Secuencia de cambios inválida.',
        );
        latest[c.shiftId] = c.after;
      }
      check(
        latest.values.whereType<Shift>().length == a.shifts.length &&
            a.shifts.every((s) => jsonEncode(s) == jsonEncode(latest[s.id])),
        'El historial no coincide con las jornadas.',
      );
      return a;
    } on Rule {
      rethrow;
    } catch (_) {
      throw const Rule('El archivo no es una copia válida de Turnia.');
    }
  }

  static String csv(Agenda a) {
    String cell(String v) {
      final safe = RegExp(r'^\s*[=+@-]').hasMatch(v) ? "'$v" : v;
      return '"${safe.replaceAll('"', '""')}"';
    }

    String clock(int n) =>
        '${(n ~/ 60).toString().padLeft(2, '0')}:${(n % 60).toString().padLeft(2, '0')}';
    final rows = [
      [
        'Registro',
        'ID',
        'Fecha',
        'Mes trabajado',
        'Tipo',
        'Entrada',
        'Salida',
        'Minutos',
        'Estado',
        'Importe',
        'Moneda',
        'Observaciones',
      ],
      for (final s in a.shifts)
        [
          'Jornada',
          s.id,
          keyDate(s.day),
          keyDate(s.day).substring(0, 7),
          [
            'Normal',
            'Adicional',
            'Vacaciones',
            'Incapacidad',
            'Día libre',
          ][s.kind.index],
          clock(s.slot.start),
          clock(s.slot.end),
          '${s.slot.minutes}',
          ['Pendiente', 'Realizado', 'Cancelado'][s.status.index],
          decimal(s.active ? s.rate : 0),
          a.prefs.currency,
          s.note,
        ],
      for (final p in a.payments)
        [
          'Pago',
          p.id,
          keyDate(p.received),
          keyDate(p.worked).substring(0, 7),
          '',
          '',
          '',
          '',
          'Cobrado',
          decimal(p.amount),
          a.prefs.currency,
          '',
        ],
    ].map((row) => row.map(cell).join(',')).join('\r\n');
    return '\uFEFF$rows';
  }
}
