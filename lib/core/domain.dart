import 'package:uuid/uuid.dart';

typedef Json = Map<String, dynamic>;
String uid() => const Uuid().v4();
DateTime date(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime plus(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);
DateTime monday(DateTime d) => plus(d, 1 - d.weekday);
DateTime month(DateTime d, [int delta = 0]) =>
    DateTime(d.year, d.month + delta);
String keyDate(DateTime d) => d.toIso8601String().substring(0, 10);
DateTime parseDay(String value) {
  final d = DateTime.parse(value);
  check(
    keyDate(d) == value && d.year >= 1900 && d.year <= 2200,
    'Fecha inválida',
  );
  return d;
}

void check(bool ok, String message) {
  if (!ok) throw Rule(message);
}

class Rule implements Exception {
  final String message;
  const Rule(this.message);
  @override
  String toString() => message;
}

int cents(String value) {
  final m = RegExp(r'^(\d{1,9})(?:[.,](\d{1,2}))?$').firstMatch(value.trim());
  if (m == null) {
    throw const Rule('Usa un importe positivo con hasta dos decimales.');
  }
  return int.parse(m[1]!) * 100 + int.parse((m[2] ?? '').padRight(2, '0'));
}

String decimal(int n) => '${n ~/ 100}.${(n % 100).toString().padLeft(2, '0')}';

extension Sum<T> on Iterable<T> {
  int total(int Function(T) get) => fold(0, (a, v) => a + get(v));
}
