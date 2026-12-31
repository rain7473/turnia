import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../ui/shared.dart';
import '../shifts/list.dart';
import 'detail.dart';

class IncomePage extends ConsumerStatefulWidget {
  const IncomePage({super.key});
  @override
  ConsumerState<IncomePage> createState() => _IncomePageState();
}

class _IncomePageState extends ConsumerState<IncomePage> {
  bool count = false;
  int length = 6;
  int? year;
  DateTime selected = month(DateTime.now());
  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final now = DateTime.now();
    final end = year == null ? month(now) : DateTime(year!, 12);
    final months = List.generate(length, (i) => month(end, i - length + 1));
    final all = months.map(a.period).toList();
    final period = a.period(selected);
    final received = a.received(selected);
    String value(int n) => money(n, a.prefs);
    final data = [
      for (final p in all)
        [
          if (count)
            p.done.length.toDouble()
          else ...[
            p.generated / 100,
            a.received(p.worked).total((v) => v.amount) / 100,
          ],
        ],
    ];
    final highest = data.expand((s) => s).fold<double>(0, math.max);
    final maxY = highest == 0
        ? 4.0
        : count
        ? math.max(4.0, (highest / 4).ceil() * 4.0)
        : highest * 1.2;
    final list = a.periods.reversed.toList();
    Widget chart() => BarChart(
      BarChartData(
        minY: 0,
        maxY: maxY,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: line, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              interval: maxY / 4,
              getTitlesWidget: (v, m) => Text(
                NumberFormat.compact(locale: 'es').format(v),
                style: label.copyWith(fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 25,
              getTitlesWidget: (v, m) {
                final d = months[v.toInt()];
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    length == 12
                        ? fmt(d, 'MMM')[0]
                        : fmt(d, 'MMM').replaceAll('.', ''),
                    style: label.copyWith(
                      fontSize: 11,
                      color: d == selected ? teal : muted,
                      fontWeight: d == selected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          handleBuiltInTouches: false,
          touchCallback: (event, response) {
            final i = response?.spot?.touchedBarGroupIndex;
            if (i != null && event is FlTapUpEvent) {
              setState(() => selected = months[i]);
            }
          },
        ),
        barGroups: [
          for (var i = 0; i < months.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 3,
              barRods: [
                for (var j = 0; j < data[i].length; j++)
                  BarChartRodData(
                    toY: data[i][j],
                    color: (j == 0 ? teal : blue).withValues(
                      alpha: months[i] == selected ? 1 : .65,
                    ),
                    width: length == 12
                        ? 6
                        : length == 6
                        ? 11
                        : 18,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Ingresos')),
      body: ListView(
        padding: inset,
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Ingresos')),
              ButtonSegment(value: true, label: Text('Turnos realizados')),
            ],
            selected: {count},
            onSelectionChanged: (v) => setState(() => count = v.single),
          ),
          gap,
          Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 5,
                  children: [
                    for (final n in [3, 6, 12])
                      ChoiceChip(
                        showCheckmark: false,
                        label: Text('$n m'),
                        selected: year == null && length == n,
                        onSelected: (_) => setState(() {
                          year = null;
                          length = n;
                          selected = month(now);
                        }),
                      ),
                    TextButton.icon(
                      onPressed: () async {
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
                        if (d != null) {
                          setState(() {
                            year = d.year;
                            length = 12;
                            selected = DateTime(year!, 1);
                          });
                        }
                      },
                      icon: const Icon(Icons.calendar_month, size: 18),
                      label: Text(year?.toString() ?? 'Año'),
                    ),
                  ],
                ),
                gap,
                Text(
                  '${fmt(months.first, 'MMM y')} – ${fmt(end, 'MMM y')}',
                  style: heading,
                ),
                small,
                Wrap(
                  spacing: 14,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Dot(teal),
                        Text(
                          count
                              ? '  Realizados'
                              : '  Generado (${a.prefs.currency})',
                          style: label,
                        ),
                      ],
                    ),
                    if (!count)
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Dot(blue),
                          Text('  Recibido', style: label),
                        ],
                      ),
                  ],
                ),
                gap,
                SizedBox(height: 180, child: chart()),
                if (highest == 0)
                  const Center(
                    child: Text(
                      'Sin actividad en este intervalo',
                      style: label,
                    ),
                  ),
                const Divider(),
                MonthPicker(selected, (d) => setState(() => selected = d)),
                if (count) ...[
                  DataLine(
                    'Turnos realizados',
                    '${period.done.length}',
                    bold: true,
                  ),
                  DataLine(
                    'Horas realizadas',
                    hours(period.done.total((s) => s.minutes)),
                  ),
                ] else ...[
                  DataLine(
                    'Generado por trabajo',
                    value(period.generated),
                    bold: true,
                  ),
                  DataLine('Proyectado', value(period.projected)),
                  DataLine(
                    'Recibido en el mes',
                    value(received.total((v) => v.amount)),
                    bold: true,
                  ),
                  for (final item in received)
                    InkWell(
                      onTap: () => open(context, PeriodDetails(item.worked)),
                      child: DataLine(
                        'De ${monthName(item.worked)}',
                        value(item.amount),
                      ),
                    ),
                ],
                Center(
                  child: TextButton(
                    onPressed: () =>
                        open(context, ShiftsPage(initial: selected)),
                    child: const Text('Ver turnos del mes'),
                  ),
                ),
              ],
            ),
          ),
          const Section('Períodos por mes trabajado'),
          if (list.isEmpty)
            const Empty(
              'Registra un turno adicional para ver su período de pago.',
              icon: Icons.account_balance_wallet_outlined,
            ),
          for (final p in list) ...[
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(monthName(p.worked), style: heading),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  Text(
                    '${p.state(now).title} · Cobro en ${monthName(p.expected)}',
                    style: label,
                  ),
                  small,
                  DataLine('Generado', value(p.generated)),
                  DataLine(
                    p.balance < 0 ? 'Cobrado de más' : 'Por cobrar',
                    value(p.balance.abs()),
                    bold: true,
                  ),
                ],
              ),
              onTap: () => open(context, PeriodDetails(p.worked)),
            ),
            small,
          ],
        ],
      ),
    );
  }
}
