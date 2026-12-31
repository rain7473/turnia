import 'package:table_calendar/table_calendar.dart';

import 'shared.dart';

class CalendarDayCell extends ConsumerWidget {
  final DateTime day;
  final List<Shift> entries;
  final bool selected, strip;
  const CalendarDayCell(
    this.day,
    this.entries, {
    super.key,
    required this.selected,
    this.strip = false,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final off = ref.watch(controllerProvider).automation.offLabel(day);
    final active = entries.where((s) => s.active);
    final doubleDay = isDouble(active);
    final tint =
        active.firstOrNull?.kind.tint ??
        (off != null ? AppColors.purple : AppColors.off);
    final fill = selected
        ? AppColors.primary
        : doubleDay && !strip
        ? AppColors.doubleShift
        : tint;
    final number = Text(
      '${day.day}',
      style: AppTypography.style(
        strip ? 15 : 13,
        FontWeight.w600,
        selected ? Colors.white : AppColors.ink,
      ),
    );
    return Semantics(
      selected: selected,
      label:
          '${fmt(day)}. ${doubleDay ? 'Doblaje. ' : ''}${active.map((s) => s.kind.title).toSet().join(', ')}',
      excludeSemantics: true,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  strip ? AppRadius.pill : AppRadius.cell,
                ),
                color: AppColors.fill(fill),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: doubleDay && !strip ? 5 : 2,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  number,
                  if (doubleDay && !strip) ...[
                    const SizedBox(width: 4),
                    Dot(
                      selected ? AppColors.doubleShift : AppColors.doubleMark,
                      size: 5,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (off != null)
            const Positioned(
              top: 2,
              right: 2,
              child: Dot(AppColors.vacationText, size: 4),
            ),
          if (!strip &&
              !doubleDay &&
              active.map((e) => e.kind).toSet().length > 1)
            Positioned(
              bottom: 2,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final k in active.map((e) => e.kind).toSet())
                    Dot(k.color, size: 4),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class MonthGrid extends ConsumerWidget {
  final DateTime day;
  final ValueChanged<DateTime> onSelected;
  final bool compact;
  final List<Shift> shifts;
  final Shift? preview;
  final VoidCallback? onOpen;
  const MonthGrid({
    super.key,
    required this.day,
    required this.onSelected,
    this.compact = false,
    this.shifts = const [],
    this.preview,
    this.onOpen,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = month(day);
    final items = <DateTime, List<Shift>>{};
    for (final s in shifts) {
      if (s.id != preview?.id && month(s.day) == current) {
        (items[s.day] ??= []).add(s);
      }
    }
    if (preview != null) {
      (items[day] ??= []).add(preview!.edit(day: day));
    }
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final row = (compact ? 33.0 : 43.0) * scale.clamp(1, 1.4);
    final today = date(ref.watch(nowProvider));
    return GlassPanel(
      grouped: true,
      padding: EdgeInsets.fromLTRB(14, 5, 14, compact ? 20 : 18),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final d = await chooseDate(context, day);
                    if (d != null && context.mounted) onSelected(d);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 3,
                    ),
                    child: Text(
                      monthName(day),
                      style: AppTypography.style(16, FontWeight.w600),
                    ),
                  ),
                ),
              ),
              if (!compact && date(day) != today)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(40, 40),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => onSelected(today),
                  child: const Text('Hoy'),
                ),
              for (final delta in [-1, 1])
                IconButton(
                  tooltip: delta < 0 ? 'Mes anterior' : 'Mes siguiente',
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 42,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed:
                      month(day, delta).year < 1900 ||
                          month(day, delta).year > 2200
                      ? null
                      : () => onSelected(month(day, delta)),
                  icon: (delta < 0 ? AppIcons.left : AppIcons.right).draw(
                    size: 18,
                  ),
                ),
            ],
          ),
          TableCalendar<Shift>(
            locale: 'es',
            focusedDay: day,
            firstDay: DateTime(1900),
            lastDay: DateTime(2200, 12, 31),
            startingDayOfWeek: StartingDayOfWeek.monday,
            headerVisible: false,
            availableGestures: AvailableGestures.horizontalSwipe,
            calendarStyle: const CalendarStyle(outsideDaysVisible: false),
            rowHeight: row,
            daysOfWeekHeight: 22 * scale.clamp(1, 1.6),
            onDaySelected: (d, _) {
              if (isSameDay(day, d) && onOpen != null) {
                onOpen!();
              } else {
                onSelected(date(d));
              }
            },
            onPageChanged: (d) {
              if (month(d) != current) onSelected(month(d));
            },
            calendarBuilders: CalendarBuilders<Shift>(
              dowBuilder: (_, d) => Center(
                child: Text(
                  'LMXJVSD'[d.weekday - 1],
                  style: AppTypography.style(
                    11,
                    FontWeight.w500,
                    AppColors.muted,
                  ),
                ),
              ),
              prioritizedBuilder: (_, d, f) => month(d) != month(f)
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2.5,
                        vertical: 2,
                      ),
                      child: SizedBox.expand(
                        child: CalendarDayCell(
                          d,
                          items[date(d)] ?? const [],
                          selected: isSameDay(day, d),
                        ),
                      ),
                    ),
            ),
          ),
          if (!compact &&
              DateTime(current.year, current.month + 1, 0).day +
                      current.weekday -
                      1 <=
                  35)
            const SizedBox(height: 18),
        ],
      ),
    );
  }
}
