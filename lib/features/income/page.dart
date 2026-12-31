import '../../ui/shared.dart';
import '../shifts/list.dart';
import 'cards.dart';
import 'detail.dart';
import 'income_chart.dart';

class IncomePage extends ConsumerStatefulWidget {
  const IncomePage({super.key, this.initialCount = false, this.initialMonth});
  final bool initialCount;
  final DateTime? initialMonth;
  @override
  ConsumerState<IncomePage> createState() => _IncomePageState();
}

class _IncomePageState extends ConsumerState<IncomePage> {
  late bool count = widget.initialCount;
  bool collected = false;
  int length = 6;
  int? year;
  DateTime? selection;
  DateTime get current => month(widget.initialMonth ?? ref.read(nowProvider));
  DateTime get selected => selection ?? current;

  void pickRange(int n) => setState(() {
    year = null;
    length = n;
    selection = null;
  });
  Future<void> chooseYear() async {
    final d = await showDialog<DateTime>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Seleccionar año'),
        content: SizedBox(
          width: 320,
          height: 330,
          child: YearPicker(
            firstDate: DateTime(1900),
            lastDate: DateTime(2200),
            selectedDate: selected,
            onChanged: (v) => Navigator.pop(c, v),
          ),
        ),
      ),
    );
    if (!mounted || d == null) return;
    setState(() {
      year = d.year;
      length = 12;
      selection = DateTime(d.year, d.year == current.year ? current.month : 12);
    });
  }

  Future<void> showMonth(DateTime initial) async {
    setState(() => selection = initial);
    var shown = initial;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => StatefulBuilder(
        builder: (context, update) {
          final a = ref.read(controllerProvider);
          final p = a.period(shown);
          final received = a.received(shown);
          String value(int amount) => money(amount, a.prefs);
          void go(Widget screen) {
            Navigator.pop(sheet);
            open(this.context, screen);
          }

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                0,
                AppSpacing.margin,
                AppSpacing.xxl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MonthPicker(shown, (d) {
                    update(() => shown = d);
                    setState(() {
                      selection = d;
                      final end = year == null ? current : DateTime(year!, 12);
                      if (d.isAfter(end) ||
                          d.isBefore(month(end, 1 - length))) {
                        year = d.year;
                        length = 12;
                      }
                    });
                  }),
                  DataLine('Turnos realizados', '${p.done.length}'),
                  DataLine(
                    'Horas realizadas',
                    hours(p.done.total((s) => s.minutes)),
                  ),
                  DataLine(
                    'Generado por trabajo',
                    value(p.generated),
                    bold: true,
                  ),
                  DataLine('Proyectado', value(p.projected)),
                  const Divider(),
                  DataLine(
                    'Recibido en el mes',
                    value(received.total((v) => v.amount)),
                    bold: true,
                  ),
                  for (final item in received)
                    InkWell(
                      onTap: () => go(PeriodDetails(item.worked)),
                      child: DataLine(
                        'De ${monthName(item.worked)}',
                        value(item.amount),
                      ),
                    ),
                  gap,
                  if (p.shifts.isNotEmpty || p.payments.isNotEmpty) ...[
                    PrimaryButton(
                      'Ver período de pago',
                      () => go(PeriodDetails(shown)),
                    ),
                    small,
                  ],
                  SecondaryButton(
                    'Ver turnos del mes',
                    () => go(ShiftsPage(initial: shown)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final now = ref.watch(nowProvider);
    final end = year == null
        ? month(widget.initialMonth ?? now)
        : DateTime(year!, 12);
    final months = List.generate(length, (i) => month(end, i - length + 1));
    final periods = a.periods;
    final byMonth = {for (final p in periods) p.worked: p};
    final range = [
      for (final m in months)
        byMonth[m] ?? Period(m, a.prefs.delay, const [], const []),
    ];
    final p = byMonth[selected] ?? a.period(selected);
    final metric = count
        ? IncomeMetric.count
        : collected
        ? IncomeMetric.collected
        : IncomeMetric.generated;
    final values = [
      for (final period in range)
        switch (metric) {
          IncomeMetric.count => period.done.length,
          IncomeMetric.generated => period.generated,
          IncomeMetric.collected =>
            a.received(period.worked).total((v) => v.amount),
        },
    ];
    final minutes = range.total((v) => v.done.total((s) => s.minutes));
    final receipts = a.received(selected);
    final total = receipts.total((v) => v.amount);
    final amount = collected ? total : p.generated;
    final summaryTitle = count
        ? 'Turnos realizados · ${intervalTitle(months, short: true).toLowerCase()}'
        : '${collected ? 'Cobrados' : 'Generados'} · ${monthName(selected)}';
    final summaryCaption = count
        ? '${minutes % 60 == 0 ? '${minutes ~/ 60} horas' : hours(minutes)} en turnos adicionales'
        : collected
        ? '${receipts.length} pagos  ·  ${compactMoney(p.generated, a.prefs)} generados'
        : '${p.done.length} realizados  ·  ${compactMoney(p.projected, a.prefs)} proyectados';
    return AppScaffold(
      title: 'Ingresos',
      subtitle: count
          ? 'Historial mensual de turnos'
          : 'Control de pagos por turnos',
      action: GlassIconButton(AppIcons.calendar, 'Seleccionar año', chooseYear),
      children: [
        IncomeSummaryCard(
          label: summaryTitle,
          value: count
              ? '${range.total((v) => v.done.length)}'
              : money(amount, a.prefs),
          caption: summaryCaption,
          count: count,
          onTap: () => showMonth(selected),
        ),
        const SizedBox(height: 7),
        GlassSelector<bool>(
          options: const {false: 'Ingresos', true: 'Turnos realizados'},
          value: count,
          onChanged: (v) => setState(() => count = v),
        ),
        const SizedBox(height: 2),
        IncomeChart(
          metric: metric,
          months: months,
          values: values,
          selected: selected,
          prefs: a.prefs,
          pickMonth: showMonth,
          pickRange: pickRange,
          chooseYear: chooseYear,
          togglePayments: () => setState(() => collected = !collected),
          wholeYear: year != null,
        ),
        if (count) ...[
          Section(monthName(selected)),
          StatPair(
            StatCard(
              '${p.done.length}',
              'Turnos realizados',
              AppColors.normal,
              AppColors.done,
            ),
            StatCard(
              '${p.pending.length}',
              'Turnos pendientes',
              AppColors.extra,
              AppColors.pending,
            ),
          ),
          const SizedBox(height: 19),
          SecondaryButton(
            'Ver historial del mes',
            () => open(context, ShiftsPage(initial: selected)),
          ),
        ] else ...[
          const Section('Períodos de pago'),
          if (periods.isEmpty)
            const Empty(
              'Registra un turno adicional para ver su período de pago.',
            ),
          // Show unpaid periods in order of collection, then recent history.
          for (final period in [
            ...periods.where((p) => p.state(now) != PayState.paid),
            ...periods.reversed.where((p) => p.state(now) == PayState.paid),
          ]) ...[
            PaymentPeriodCard(
              period,
              a.prefs,
              now,
              () => open(context, PeriodDetails(period.worked)),
            ),
            small,
          ],
          SecondaryButton(
            collected ? 'Ver ingresos generados' : 'Ver ingresos cobrados',
            () => setState(() => collected = !collected),
          ),
          small,
          SecondaryButton(
            'Ver turnos del mes',
            () => open(context, ShiftsPage(initial: selected)),
          ),
        ],
      ],
    );
  }
}
