import '../../ui/shared.dart';
import '../shifts/list.dart';
import 'cards.dart';

class PeriodDetails extends ConsumerWidget {
  final DateTime worked;
  const PeriodDetails(this.worked, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(controllerProvider);
    final p = a.period(worked);
    final state = p.state(ref.watch(nowProvider));
    final rates = {
      for (final s in p.shifts)
        if (s.active) s.rate,
    }.toList()..sort();
    final receipts = p.payments.toList()
      ..sort((a, b) => b.received.compareTo(a.received));
    String value(int amount) => money(amount, a.prefs);
    final paid = state == PayState.paid;
    return AppScaffold(
      back: true,
      navIndex: 3,
      title: monthName(worked),
      subtitle: 'Período de pago',
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: StatusBadge(
            state.title,
            paid ? AppColors.normal : AppColors.doubleShift,
            foreground: paid ? AppColors.done : AppColors.orange,
          ),
        ),
        const SizedBox(height: 13),
        GlassPanel(
          grouped: true,
          effect: AppGlassEffects.chart,
          minHeight: 155,
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ingresos generados', style: AppTypography.subtitle),
              small,
              Text(
                value(p.generated),
                style: AppTypography.style(38, FontWeight.w700),
              ),
              const Divider(height: 20, color: AppColors.grid),
              DataLine('Fecha estimada de cobro', monthName(p.expected)),
            ],
          ),
        ),
        gap,
        StatPair(
          StatCard(
            '${p.done.length}',
            'Realizados',
            AppColors.normal,
            AppColors.done,
          ),
          StatCard(
            '${p.pending.length}',
            'Por realizar',
            AppColors.extra,
            AppColors.pending,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        StatPair(
          StatCard(
            compactMoney(p.collected, a.prefs),
            'Cobrado',
            AppColors.off,
            AppColors.ink,
          ),
          StatCard(
            compactMoney(p.projected, a.prefs),
            'Proyectado',
            AppColors.selected,
            AppColors.accent,
          ),
        ),
        gap,
        GlassPanel(
          grouped: true,
          effect: AppGlassEffects.chart,
          minHeight: 90,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          child: Column(
            children: [
              if (rates.length < 2)
                DataLine(
                  'Tarifa por turno',
                  rates.isEmpty ? '—' : value(rates.single),
                )
              else
                DataLine('Tarifas del período', rates.map(value).join(' · ')),
              const SizedBox(height: AppSpacing.md),
              DataLine(
                p.balance < 0 ? 'Cobrado de más' : 'Pendiente de cobro',
                value(p.balance.abs()),
              ),
            ],
          ),
        ),
        gap,
        Panel(
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ver turnos realizados',
                  style: AppTypography.style(
                    14,
                    FontWeight.w600,
                    AppColors.accent,
                  ),
                ),
              ),
              AppIcons.right.draw(size: 18),
            ],
          ),
          onTap: () => open(
            context,
            ShiftsPage(initial: worked, initialFilter: Status.done),
          ),
        ),
        if (p.balance > 0) ...[
          small,
          PrimaryButton(
            'Marcar período como cobrado',
            () => open(context, PaymentForm(p, full: true)),
          ),
          small,
          SecondaryButton(
            'Registrar pago',
            () => open(context, PaymentForm(p)),
          ),
        ],
        const Section('Historial de pagos'),
        if (receipts.isEmpty) const Empty('No hay pagos registrados.'),
        for (final item in receipts) ...[
          Panel(DataLine(fmt(item.received), value(item.amount), bold: true)),
          small,
        ],
      ],
    );
  }
}

class PaymentForm extends ConsumerStatefulWidget {
  final Period period;
  final bool full;
  const PaymentForm(this.period, {super.key, this.full = false});
  @override
  ConsumerState<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends ConsumerState<PaymentForm> {
  DateTime day = date(DateTime.now());
  late String amount = widget.full ? decimal(widget.period.balance) : '';
  bool busy = false;
  Future<void> submit() async {
    if (busy) return;
    setState(() => busy = true);
    final ok = await save(
      context,
      ref,
      (a, c) => a.pay(Payment(widget.period.worked, day, cents(amount))),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.period;
    final prefs = ref.watch(controllerProvider).prefs;
    return AppScaffold(
      back: true,
      title: 'Registrar pago',
      subtitle: 'Mes trabajado · ${monthName(p.worked)}',
      children: [
        GlassPanel(
          grouped: true,
          gradient: AppGradients.income,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Saldo pendiente', style: AppTypography.subtitle),
              small,
              Text(money(p.balance, prefs), style: AppTypography.title),
            ],
          ),
        ),
        gap,
        TextFormField(
          initialValue: amount,
          readOnly: widget.full,
          decoration: InputDecoration(
            labelText: 'Importe recibido (${prefs.currency})',
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (v) => amount = v,
        ),
        gap,
        Panel(
          Row(
            children: [
              Expanded(child: DataLine('Fecha de cobro', fmt(day))),
              const SizedBox(width: AppSpacing.sm),
              AppIcons.calendar.draw(size: 20),
            ],
          ),
          onTap: () async {
            final d = await chooseDate(context, day, last: DateTime.now());
            if (d != null && mounted) setState(() => day = d);
          },
        ),
        gap,
        PrimaryButton(
          widget.full ? 'Confirmar cobro completo' : 'Guardar pago',
          busy ? null : submit,
        ),
      ],
    );
  }
}
