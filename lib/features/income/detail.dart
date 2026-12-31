import '../../ui/shared.dart';
import '../shifts/list.dart';

class PeriodDetails extends ConsumerWidget {
  final DateTime worked;
  const PeriodDetails(this.worked, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(controllerProvider);
    final p = a.period(worked);
    String value(int n) => money(n, a.prefs);
    final receipts = p.payments.toList()
      ..sort((a, b) => b.received.compareTo(a.received));
    return Scaffold(
      appBar: AppBar(title: const Text('Período de pago')),
      body: ListView(
        padding: inset,
        children: [
          const Text('Mes trabajado', style: label),
          Text(
            monthName(worked),
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),
          gap,
          Panel(
            Column(
              children: [
                DataLine('Estado', p.state(DateTime.now()).title, bold: true),
                DataLine('Cobro estimado', monthName(p.expected)),
                const Divider(),
                DataLine('Turnos realizados', '${p.done.length}'),
                DataLine('Turnos pendientes', '${p.pending.length}'),
                DataLine('Generado', value(p.generated)),
                DataLine('Proyectado', value(p.projected)),
                DataLine('Cobrado', value(p.collected)),
                const Divider(),
                DataLine(
                  p.balance < 0 ? 'Cobrado de más' : 'Saldo pendiente',
                  value(p.balance.abs()),
                  bold: true,
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => open(context, ShiftsPage(initial: worked)),
            icon: const Icon(Icons.event_note_outlined),
            label: const Text('Ver turnos del mes'),
          ),
          if (p.balance > 0) ...[
            FilledButton.icon(
              onPressed: () => open(context, PaymentForm(p)),
              icon: const Icon(Icons.add),
              label: const Text('Registrar pago'),
            ),
            small,
            OutlinedButton(
              onPressed: () => open(context, PaymentForm(p, full: true)),
              child: const Text('Marcar como cobrado'),
            ),
          ],
          const Section('Historial de pagos'),
          if (receipts.isEmpty)
            const Empty(
              'No hay pagos registrados.',
              icon: Icons.receipt_long_outlined,
            ),
          for (final item in receipts) ...[
            Panel(DataLine(fmt(item.received), value(item.amount), bold: true)),
            small,
          ],
        ],
      ),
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
  @override
  Widget build(BuildContext context) {
    final p = widget.period;
    final prefs = ref.watch(controllerProvider).prefs;
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar pago')),
      body: ListView(
        padding: inset,
        children: [
          DataLine('Mes trabajado', monthName(p.worked)),
          DataLine('Saldo', money(p.balance, prefs), bold: true),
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
            DataLine('Fecha de cobro', fmt(day)),
            onTap: () async {
              final d = await chooseDate(context, day, last: DateTime.now());
              if (d != null) setState(() => day = d);
            },
          ),
          gap,
          FilledButton(
            onPressed: () async {
              final ok = await save(
                context,
                ref,
                (a, c) => a.pay(Payment(p.worked, day, cents(amount))),
              );
              if (ok && context.mounted) Navigator.pop(context);
            },
            child: Text(
              widget.full ? 'Confirmar cobro completo' : 'Guardar pago',
            ),
          ),
        ],
      ),
    );
  }
}
