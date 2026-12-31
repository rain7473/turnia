import '../../core/agenda.dart';

typedef Reminder = ({DateTime at, String title, String body, String key});
List<Reminder> reminders(Agenda a, DateTime now) {
  final p = a.prefs;
  final result = <Reminder>[];
  void add(DateTime when, String key, String title, String body) {
    if (when.isAfter(now)) {
      result.add((
        at: when,
        title: title,
        body: body,
        key: '$key/${when.millisecondsSinceEpoch}/$body',
      ));
    }
  }

  for (final s
      in a
          .between(plus(now, -1), plus(now, 90))
          .where((s) => s.kind.work && s.status == Status.pending)) {
    if (s.extra ? p.extraAlert : p.normalAlert) {
      for (final lead in (s.extra ? p.extraLeads : p.normalLeads).toSet()) {
        add(
          s.start.subtract(Duration(minutes: lead)),
          'start/${s.id}/$lead',
          s.extra ? 'Turno adicional' : 'Jornada normal',
          '${keyDate(s.day)} · ${s.slot.start ~/ 60}:${(s.slot.start % 60).toString().padLeft(2, '0')} – ${s.slot.end ~/ 60}:${(s.slot.end % 60).toString().padLeft(2, '0')} · En $lead min.',
        );
      }
    }
    if (s.extra && p.confirmAlert && !a.automation.autoComplete) {
      add(
        s.end.add(const Duration(minutes: 5)),
        'end/${s.id}/${keyDate(s.day)}',
        '¿Realizaste tu turno?',
        'Confírmalo en Mis turnos.',
      );
    }
  }
  if (p.payAlert) {
    for (final period in a.periods.where((v) => v.balance > 0)) {
      final d = period.expected;
      for (final lead in p.paymentLeads.toSet()) {
        add(
          DateTime(d.year, d.month, 1, 9).subtract(Duration(minutes: lead)),
          'pay/${keyDate(period.worked)}/$lead',
          'Cobro previsto en ${d.month}/${d.year}',
          'Revisa el período de ${period.worked.month}/${period.worked.year}.',
        );
      }
    }
  }
  return result..sort((a, b) => a.at.compareTo(b.at));
}

abstract interface class Alerts {
  Future<bool> request();
  Future<void> sync(Agenda agenda);
}
