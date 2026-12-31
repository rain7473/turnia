import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../ui/shared.dart';

enum IncomeMetric {
  generated('Ingresos generados por mes'),
  collected('Ingresos cobrados por mes'),
  count('Turnos realizados por mes');

  final String title;
  const IncomeMetric(this.title);
}

String intervalTitle(List<DateTime> months, {bool short = false}) {
  final first = months.first, last = months.last;
  final format = short ? 'MMM' : 'MMMM';
  final start = fmt(first, first.year == last.year ? format : '$format y');
  final end = fmt(last, '$format y');
  return '$start – $end';
}

class IncomeChart extends StatelessWidget {
  const IncomeChart({
    super.key,
    required this.metric,
    required this.months,
    required this.values,
    required this.selected,
    required this.prefs,
    required this.pickMonth,
    required this.pickRange,
    required this.chooseYear,
    required this.togglePayments,
    required this.wholeYear,
  });
  final IncomeMetric metric;
  final List<DateTime> months;
  // The series retains integer cents or integer counts until rendering.
  final List<int> values;
  final DateTime selected;
  final Preferences prefs;
  final ValueChanged<DateTime> pickMonth;
  final ValueChanged<int> pickRange;
  final VoidCallback chooseYear, togglePayments;
  final bool wholeYear;
  bool get count => metric == IncomeMetric.count;
  String _label(int amount) {
    if (count) return '$amount';
    if (amount.abs() < 1000000) return compactMoney(amount, prefs);
    final symbol = prefs.currency == 'USD' ? r'$' : '${prefs.currency} ';
    return '$symbol${NumberFormat.compact(locale: 'es').format(amount / 100)}';
  }

  @override
  Widget build(BuildContext context) {
    final high = values.reduce(math.max);
    final base = count ? 1 : 100;
    // Four equal grid intervals, rounded to a useful unit. For small
    // amounts the interval can be less than one currency unit.
    var magnitude = high >= 4 * base ? base : 1;
    while (magnitude <= high ~/ 40) {
      magnitude *= 10;
    }
    final step = math.max(1, (high / (4 * magnitude)).ceil()) * magnitude;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final title = Text(metric.title, style: AppTypography.body);
    return GlassPanel(
      grouped: true,
      minHeight: 246,
      effect: AppGlassEffects.chart,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (count)
            title
          else
            Semantics(
              button: true,
              hint: metric == IncomeMetric.collected
                  ? 'Ver generados'
                  : 'Ver cobrados',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: togglePayments,
                child: Row(
                  children: [
                    Expanded(child: title),
                    AppIcons.repeat.draw(size: 16, color: AppColors.accent),
                  ],
                ),
              ),
            ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              GestureDetector(
                onTap: chooseYear,
                child: Text(
                  intervalTitle(months),
                  style: AppTypography.style(
                    11,
                    FontWeight.w500,
                    AppColors.muted,
                  ),
                ),
              ),
              Wrap(
                children: [
                  for (final n in [3, 6, 12])
                    Semantics(
                      button: true,
                      selected: !wholeYear && n == months.length,
                      label: 'Últimos $n meses',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => pickRange(n),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 8,
                          ),
                          child: Text(
                            '$n m',
                            style: AppTypography.style(
                              11,
                              FontWeight.w600,
                              !wholeYear && n == months.length
                                  ? AppColors.accent
                                  : AppColors.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (high == 0)
            SizedBox(
              height: 148 * scale,
              child: Center(
                child: Text(
                  'Sin actividad en este intervalo',
                  style: AppTypography.subtitle,
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, c) {
                final labelStyle = AppTypography.style(
                  10,
                  FontWeight.w500,
                  AppColors.muted,
                );
                final labelWidth = math.min(
                  c.maxWidth * .38,
                  math.max(35.0, (_label(step * 4).length * 6.5 + 4)) * scale,
                );
                final slot = (c.maxWidth - labelWidth) / months.length;
                final short = slot < 25 * scale;
                final height = 120 * math.max(1.0, scale);
                final selectedIndex = months.indexOf(selected);
                final labelHeight = 26 * scale;
                final labelTop = height + 10 * scale;
                return SizedBox(
                  height: height + labelHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (int i = 0; i < 5; i++)
                        Positioned(
                          top: height * i / 4 - 6 * scale,
                          left: 0,
                          width: labelWidth,
                          child: Text(
                            _label(step * (4 - i)),
                            textAlign: TextAlign.end,
                            style: labelStyle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      Positioned(
                        left: labelWidth,
                        top: 0,
                        bottom: labelHeight,
                        right: 0,
                        child: BarChart(
                          BarChartData(
                            minY: 0,
                            maxY: 4.0 * step,
                            alignment: BarChartAlignment.spaceAround,
                            titlesData: const FlTitlesData(show: false),
                            borderData: FlBorderData(
                              show: true,
                              border: const Border.symmetric(
                                horizontal: BorderSide(color: AppColors.grid),
                              ),
                            ),
                            gridData: FlGridData(
                              drawVerticalLine: false,
                              horizontalInterval: step.toDouble(),
                              getDrawingHorizontalLine: (_) => const FlLine(
                                color: AppColors.grid,
                                strokeWidth: 1,
                              ),
                            ),
                            barTouchData: BarTouchData(
                              handleBuiltInTouches: false,
                              touchTooltipData: BarTouchTooltipData(
                                tooltipPadding: EdgeInsets.zero,
                                tooltipMargin: 4,
                                fitInsideHorizontally: true,
                                getTooltipColor: (_) => Colors.transparent,
                                getTooltipItem: (group, i, rod, j) =>
                                    BarTooltipItem(
                                      _label(values[i]),
                                      AppTypography.tag,
                                    ),
                              ),
                            ),
                            barGroups: [
                              for (int i = 0; i < months.length; i++)
                                BarChartGroupData(
                                  x: i,
                                  showingTooltipIndicators:
                                      i == selectedIndex && values[i] != 0
                                      ? const [0]
                                      : const [],
                                  barRods: [
                                    BarChartRodData(
                                      toY: values[i].toDouble(),
                                      width: math.min(27.0, slot * .60),
                                      color: i == selectedIndex
                                          ? AppColors.primary
                                          : AppColors.bar,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.bar,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          duration: Duration.zero,
                        ),
                      ),
                      // Entire columns remain selectable, including months with no bar.
                      Positioned.fill(
                        left: labelWidth,
                        child: Row(
                          children: [
                            for (int i = 0; i < months.length; i++)
                              Expanded(
                                child: Semantics(
                                  button: true,
                                  label:
                                      '${monthName(months[i])}, ${count ? values[i] : money(values[i], prefs)}',
                                  selected: i == selectedIndex,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => pickMonth(months[i]),
                                    child: Padding(
                                      padding: EdgeInsets.only(top: labelTop),
                                      child: ExcludeSemantics(
                                        child: Text(
                                          short
                                              ? fmt(months[i], 'MMM')[0]
                                              : fmt(
                                                  months[i],
                                                  'MMM',
                                                ).substring(0, 3),
                                          textAlign: TextAlign.center,
                                          style: labelStyle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
