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
      add(
        s.start.subtract(Duration(minutes: p.lead)),
        'start/${s.id}',
        s.extra ? 'Turno adicional' : 'Jornada normal',
        p.lead == 0 ? 'Es hora de comenzar.' : 'Comienza en ${p.lead} min.',
      );
    }
    if (s.extra && p.confirmAlert && !a.automation.autoComplete) {
      add(
        s.end.add(const Duration(minutes: 5)),
        'end/${s.id}',
        '¿Realizaste tu turno?',
        'Confírmalo en Mis turnos.',
      );
    }
  }
  if (p.payAlert) {
    for (final period in a.periods.where((v) => v.balance > 0)) {
      final d = period.expected;
      add(
        DateTime(d.year, d.month, 1 - p.payLead, 9),
        'pay/${keyDate(period.worked)}',
        'Cobro previsto en ${d.month}/${d.year}',
        'Revisa el período de ${period.worked.month}/${period.worked.year}.',
      );
    }
  }
  return result..sort((a, b) => a.at.compareTo(b.at));
}

abstract interface class Alerts {
  Future<bool> request();
  Future<void> sync(Agenda agenda);
}
