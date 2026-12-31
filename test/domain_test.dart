import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:turnia/core/agenda.dart';
import 'package:turnia/features/notifications/reminders.dart';
import 'package:turnia/data/database.dart';
import 'package:turnia/data/backup.dart';

void main() {
  final d = DateTime(2024, 12, 31);
  Shift extra({
    DateTime? day,
    Status status = Status.done,
    int rate = 12505,
    Slot slot = const Slot(900, 1380),
  }) => Shift(
    kind: Kind.extra,
    day: day ?? d,
    slot: slot,
    rate: rate,
    status: status,
  );
  final normal = Shift(day: d, kind: Kind.normal, slot: const Slot(420, 900));
  const empty = Agenda();
  test('Doblaje sin duplicación y cancelación reversible', () {
    final s = extra();
    final a = empty.update([s, normal]);
    expect(a.shifts.length, 2);
    expect(isDouble(a.onDay(d)), isTrue);
    expect(a.period(d).generated, 12505);
    final b = a.update([s.edit(status: Status.cancelled)]);
    expect(isDouble(b.shifts), isFalse);
    expect(b.period(d).projected, 0);
    expect(b.period(d).generated, 0);
    expect(b.period(d).cancelled, 1);
    final pending = b.update([s.edit(status: Status.pending)]);
    expect(pending.period(d).generated, 0);
    expect(pending.period(d).projected, 12505);
  });
  test('Noche de fin de año, conflicto al día siguiente y límite contiguo', () {
    final s = extra(slot: const Slot(1320, 420));
    expect(s.end, DateTime(2025, 1, 1, 7));
    expect(s.minutes, 540);
    final next = normal.edit(day: plus(d, 1));
    expect(
      () => empty.update([s, next.edit(slot: const Slot(419, 900))]),
      throwsA(isA<Rule>()),
    );
    expect(empty.update([s, next]).shifts.length, 2);
    expect(
      () => empty.update([extra(slot: const Slot(50, 50))]),
      throwsA(isA<Rule>()),
    );
  });
  test('Movimiento y permuta preservan ID, motivo y tarifa entre años', () {
    final s = extra(), other = extra(day: DateTime(2025, 3), rate: 10);
    final a = empty.update([s, other]);
    final b = a.update([s.edit(day: DateTime(2025, 1))], reason: 'Guardia');
    expect(b.history.last.before!.day, d);
    expect(b.history.last.reason, 'Guardia');
    expect(b.history.last.after!.id, s.id);
    expect(b.period(d).generated, 0);
    final c = b.swap(b.shifts.first, other, 'Permuta');
    expect(c.shifts.length, 2);
    expect(c.period(other.day).generated, 12505);
    expect(c.period(DateTime(2025)).generated, 10);
    expect(c.shifts.last.id, s.id);
  });
  test('Tarifa histórica, centavos y mes estimado', () {
    final a = empty.update([extra()]);
    expect(a.period(d).expected, DateTime(2025, 2));
    final b = a.copy(prefs: const Preferences(rate: 45000, delay: 4));
    expect(b.period(d).generated, 12505);
    expect(b.period(d).expected, DateTime(2025, 4));
    expect(month(DateTime(2025, 1, 31), 2), DateTime(2025, 3));
    expect(cents('0,01'), 1);
    expect(cents('100.9'), 10090);
    for (final text in ['', '-10', '1.111', 'NaN']) {
      expect(() => cents(text), throwsA(isA<Rule>()));
    }
  });
  test('Pagos parciales, duplicado, historial y protección en ambos meses', () {
    final s = extra();
    final date = DateTime(2025, 2, 3);
    final a = empty.update([s]).pay(Payment(month(d), date, 5000));
    expect(a.period(d).state(date), PayState.partial);
    expect(a.received(date).single.amount, 5000);
    expect(a.received(d), isEmpty);
    expect(() => a.pay(Payment(month(d), date, 5000)), throwsA(isA<Rule>()));
    expect(() => a.pay(Payment(month(d), date, 7506)), throwsA(isA<Rule>()));
    final b = a.pay(Payment(month(d), date, 7505));
    expect(b.period(d).state(date), PayState.paid);
    final next = s.edit(day: date);
    expect(() => b.update([next]), throwsA(isA<PaidMonth>()));
    final c = b.update([next], confirmed: true);
    expect(c.period(d).balance, -12505);
    expect(c.period(d).payments.length, 2);
    expect(() => c.update([s]), throwsA(isA<PaidMonth>()));
  });
  test('Plantillas independientes y copia con la nueva tarifa', () {
    final a = empty.update([normal, extra()]);
    final plan = WeekPlan.copy(d, a.shifts);
    expect(plan.minutes, 960);
    final week = plan.apply(plus(d, 7), 5050);
    expect(week.last.day, plus(d, 7));
    expect(week.last.rate, 5050);
    expect(week.first.id, isNot(normal.id));
  });
  test('Recordatorios según hora local, cambio de fecha y cancelación', () {
    final s = extra(status: Status.pending, slot: const Slot(1320, 420));
    const p = Preferences(
      extraAlert: true,
      confirmAlert: true,
      payAlert: true,
      lead: 45,
    );
    final a = const Agenda(prefs: p).update([s]);
    final r = reminders(a, d);
    expect(r.first.at, DateTime(2024, 12, 31, 21, 15));
    expect(r.last.at, DateTime(2025, 1, 1, 7, 5));
    final b = a.update([s.edit(day: plus(d, 3))]);
    expect(reminders(b, d).first.key, isNot(r.first.key));
    expect(reminders(b.update([s.edit(status: Status.cancelled)]), d), isEmpty);
    final done = b.update([s.edit(status: Status.done)]);
    expect(reminders(done, d).single.at, DateTime(2025, 1, 31, 9));
    expect(reminders(done.pay(Payment(month(d), d, 12505)), d), isEmpty);
  });
  test('SQLite al reabrir, restauración atómica y copia alterada', () async {
    final dir = await Directory.systemTemp.createTemp('turnia-test');
    final file = File('${dir.path}/turnia.sqlite');
    final db = TurniaDb.file(file);
    final s = extra();
    final a = empty
        .update([normal, s])
        .update([s.edit(note: '=prueba, ñ')])
        .pay(Payment(month(d), d, 100))
        .savePlan(
          const WeekPlan('A', [PatternDay(0, Kind.extra, Slot(120, 720))]),
        )
        .copy(prefs: const Preferences(rate: 1000));
    await db.save(await db.load(), a);
    await db.close();
    final reopened = TurniaDb.file(file);
    addTearDown(() async {
      await reopened.close();
      await dir.delete(recursive: true);
    });
    final persisted = await reopened.load();
    expect(jsonEncode(persisted), jsonEncode(a));
    final raw = Backup.encode(persisted);
    expect(
      () => Backup.decode(raw.replaceFirst('12505', '10000')),
      throwsA(isA<Rule>()),
    );
    expect(() => Backup.decode('{}'), throwsA(isA<Rule>()));
    final replacement = Backup.decode(raw);
    await reopened.save(persisted, empty);
    expect((await reopened.load()).payments, isEmpty);
    await reopened.save(empty, replacement);
    expect(jsonEncode(await reopened.load()), jsonEncode(a));
    expect(Backup.csv(a), contains("'=prueba"));
  });
}
