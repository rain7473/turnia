import 'domain.dart';
import '../features/automation/domain.dart';
export '../features/automation/domain.dart';
import '../features/shifts/domain.dart';
import '../features/settings/domain.dart';
import '../features/planner/domain.dart';
import '../features/income/domain.dart';
export 'domain.dart';
export '../features/shifts/domain.dart';
export '../features/settings/domain.dart';
export '../features/planner/domain.dart';
export '../features/income/domain.dart';

class PaidMonth implements Exception {
  final Set<DateTime> months;
  PaidMonth(this.months);
}

class Agenda {
  final Automation automation;
  final Preferences prefs;
  final List<Shift> shifts;
  final List<Change> history;
  final List<Payment> payments;
  final List<WeekPlan> plans;
  const Agenda({
    this.automation = const Automation(),
    this.prefs = const Preferences(),
    this.shifts = const [],
    this.history = const [],
    this.payments = const [],
    this.plans = const [],
  });
  Agenda copy({
    Automation? automation,
    Preferences? prefs,
    List<Shift>? shifts,
    List<Change>? history,
    List<Payment>? payments,
    List<WeekPlan>? plans,
  }) => Agenda(
    automation: automation ?? this.automation,
    prefs: prefs ?? this.prefs,
    shifts: shifts ?? this.shifts,
    history: history ?? this.history,
    payments: payments ?? this.payments,
    plans: plans ?? this.plans,
  );
  List<Shift> onDay(DateTime d) {
    final list = shifts.where((s) => s.day == date(d)).toList();
    final slot = automation.regular(d);
    if (slot != null &&
        !list.any((s) => s.kind == Kind.normal) &&
        !list.any(
          (s) =>
              s.active &&
              s.start.isBefore(slot.until(d)) &&
              s.end.isAfter(slot.at(d)),
        )) {
      list.add(
        Shift(
          id: 'regular-${keyDate(d)}',
          day: date(d),
          slot: slot,
          kind: Kind.normal,
          created: date(d).toUtc(),
          updated: date(d).toUtc(),
        ),
      );
    }
    return list..sort(byTime);
  }

  List<Shift> between(DateTime start, DateTime end) => [
    for (var d = date(start); d.isBefore(end); d = plus(d, 1)) ...onDay(d),
  ];
  Agenda reconcile(DateTime now) {
    if (!automation.autoComplete) return this;
    final changes = shifts
        .where(
          (s) =>
              s.extra &&
              s.status == Status.pending &&
              !s.end.isAfter(now) &&
              !automation.manualPending.contains(s.id) &&
              (automation.autoFrom == null ||
                  !s.end.isBefore(automation.autoFrom!)),
        )
        .map((s) => s.edit(status: Status.done))
        .toList();
    if (changes.isEmpty) return this;
    return copy(
      shifts: [
        for (final s in shifts)
          changes.where((v) => v.id == s.id).firstOrNull ?? s,
      ],
      history: [
        ...history,
        for (final s in changes)
          Change(
            shifts.firstWhere((v) => v.id == s.id),
            s,
            'Confirmación automática',
            time: now.toUtc(),
          ),
      ],
    );
  }

  Period period(DateTime d) => Period(month(d), prefs.delay, shifts, payments);
  List<Payment> received(DateTime d) =>
      payments.where((p) => month(p.received) == month(d)).toList();
  List<Shift> conflictsFor(List<Shift> proposed) {
    check(proposed.isNotEmpty, 'Selecciona al menos una jornada.');
    for (final s in proposed) {
      s.validate();
    }
    checkSchedule(proposed);
    return shifts
        .where(
          (s) =>
              s.active &&
              proposed.any(
                (v) => s.start.isBefore(v.end) && s.end.isAfter(v.start),
              ),
        )
        .toList();
  }

  List<Period> get periods {
    final byMonth = <DateTime, List<Shift>>{};
    final receipts = <DateTime, List<Payment>>{};
    for (final s in shifts.where((s) => s.extra)) {
      (byMonth[month(s.day)] ??= []).add(s);
    }
    for (final p in payments) {
      (receipts[p.worked] ??= []).add(p);
    }
    final months = {...byMonth.keys, ...receipts.keys}.toList()..sort();
    return [
      for (final m in months)
        Period(m, prefs.delay, byMonth[m] ?? const [], receipts[m] ?? const []),
    ];
  }

  Agenda update(
    List<Shift> changes, {
    Set<String> remove = const {},
    String reason = '',
    bool confirmed = false,
  }) {
    var config = automation;
    final virtual = <Shift>[];
    for (final id in {...remove, ...changes.map((s) => s.id)}) {
      if (id.startsWith('regular-') && !shifts.any((s) => s.id == id)) {
        final day = parseDay(id.substring(8));
        final v = onDay(day).where((s) => s.id == id).firstOrNull;
        if (v != null) virtual.add(v);
        config = config.copy(
          exceptions: [
            ...config.exceptions.where((e) => e.day != day),
            WorkException(day, 'skipped', 'Jornada individual modificada'),
          ],
        );
      }
    }
    final old = {
      for (final s in [...shifts, ...virtual]) s.id: s,
    };
    final touched = {...remove, for (final s in changes) s.id};
    check(
      touched.length == changes.length + remove.length &&
          remove.every(old.containsKey),
      'Selección de jornadas inválida.',
    );
    final next = [
      for (final s in shifts)
        if (!touched.contains(s.id)) s,
      ...changes,
    ]..sort(byTime);
    for (final s in changes) {
      s.validate();
    }
    for (final s in changes) {
      check(
        !(s.active &&
            s.kind == Kind.normal &&
            automation.offLabel(s.day) != null &&
            !(s.id == 'regular-${keyDate(s.day)}' &&
                automation.exception(s.day)?.type == 'skipped')),
        'Ese día es libre. Configura una excepción laboral antes de añadir una jornada normal.',
      );
    }
    final checkDays = {
      for (final s in changes) ...[plus(s.day, -1), s.day, plus(s.day, 1)],
    };
    checkSchedule([
      ...next,
      for (final d in checkDays)
        if (config.regular(d) != null &&
            !next.any((s) => s.kind == Kind.normal && s.day == d))
          Shift(day: d, slot: config.regular(d)!, kind: Kind.normal),
    ]);
    final affected = {
      for (final s in [
        ...changes,
        ...shifts.where((s) => touched.contains(s.id)),
      ])
        if (s.extra) month(s.day),
    };
    final paid = payments.map((p) => p.worked).toSet().intersection(affected);
    if (paid.isNotEmpty && !confirmed) throw PaidMonth(paid);
    return copy(
      automation: config.copy(
        manualPending: {
          ...config.manualPending,
          for (final s in changes)
            if (s.extra &&
                s.status == Status.pending &&
                old[s.id]?.status == Status.done)
              s.id,
        },
      ),
      shifts: next,
      history: [
        ...history,
        for (final s in virtual)
          Change(null, s, 'Jornada recurrente materializada'),
        for (final id in remove) Change(old[id], null, reason),
        for (final s in changes)
          Change(
            old[s.id],
            s,
            reason.isEmpty && s.extra && s.status == Status.done
                ? 'Confirmación manual'
                : reason,
          ),
      ],
    );
  }

  Agenda swap(Shift a, Shift b, String reason, {bool confirmed = false}) {
    check(
      a.extra && b.extra && a.day != b.day,
      'Selecciona dos turnos de fechas diferentes.',
    );
    return update(
      [a.edit(day: b.day), b.edit(day: a.day)],
      reason: reason,
      confirmed: confirmed,
    );
  }

  Agenda pay(Payment p) {
    p.validate();
    check(
      !p.received.isAfter(date(DateTime.now())),
      'El cobro no puede estar en el futuro.',
    );
    check(
      !payments.any((v) => v.id == p.id || v.fingerprint == p.fingerprint),
      'Ya existe ese pago en la misma fecha.',
    );
    check(
      p.amount <= period(p.worked).balance,
      'El pago supera el saldo pendiente.',
    );
    return copy(payments: [...payments, p]);
  }

  Agenda savePlan(WeekPlan plan) {
    plan.validate();
    return copy(plans: [...plans.where((p) => p.name != plan.name), plan]);
  }

  static int byTime(Shift a, Shift b) => a.start.compareTo(b.start);
  Json toJson() => {
    'automation': automation.toJson(),
    'prefs': prefs,
    'shifts': shifts,
    'history': history,
    'payments': payments,
    'plans': plans,
  };
  factory Agenda.read(Json j) {
    final a = Agenda(
      automation: Automation.read(j['automation']),
      prefs: Preferences.read(j['prefs']),
      shifts: [for (final v in j['shifts']) Shift.read(v)]..sort(byTime),
      history: [for (final v in j['history']) Change.read(v)],
      payments: [for (final v in j['payments']) Payment.read(v)],
      plans: [for (final v in j['plans']) WeekPlan.read(v)],
    );
    for (final keys in [
      a.shifts.map((s) => s.id),
      a.history.map((v) => v.id),
      a.payments.map((p) => p.id),
      a.payments.map((p) => p.fingerprint),
      a.plans.map((p) => p.name),
    ]) {
      check(
        keys.every((k) => k.trim().isNotEmpty) &&
            keys.toSet().length == keys.length,
        'Duplicados o identificadores inválidos.',
      );
    }
    checkSchedule(a.shifts);
    return a;
  }
}
