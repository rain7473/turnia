import 'package:table_calendar/table_calendar.dart';

import '../../ui/shared.dart';
import '../planner/page.dart';
import '../shifts/cards.dart';

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});
  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  DateTime day = date(DateTime.now());
  bool weekly = false;
  void select(DateTime d) => setState(() => day = date(d));
  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final first = weekly ? monday(day) : month(day),
        last = weekly ? plus(monday(day), 7) : month(day, 1);
    final minutes = a.shifts
        .where((s) => !s.day.isBefore(first) && s.day.isBefore(last))
        .total((s) => s.minutes);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendario'),
        actions: [
          TextButton(
            onPressed: () => select(DateTime.now()),
            child: const Text('Hoy'),
          ),
          IconButton(
            tooltip: 'Planificar semana',
            icon: const Icon(Icons.date_range_outlined),
            onPressed: () async {
              final d = await open<DateTime>(context, Planner(day));
              if (d != null && mounted) select(d);
            },
          ),
        ],
      ),
      body: ListView(
        padding: inset,
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Mes')),
              ButtonSegment(value: true, label: Text('Semana')),
            ],
            selected: {weekly},
            onSelectionChanged: (v) => setState(() => weekly = v.single),
          ),
          gap,
          Panel(
            Column(
              children: [
                TableCalendar<Shift>(
                  locale: 'es',
                  firstDay: DateTime(1900),
                  lastDay: DateTime(2200, 12, 31),
                  focusedDay: day,
                  startingDayOfWeek: StartingDayOfWeek.monday,
                  calendarFormat: weekly
                      ? CalendarFormat.week
                      : CalendarFormat.month,
                  availableGestures: AvailableGestures.horizontalSwipe,
                  headerStyle: HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextStyle: heading,
                    titleTextFormatter: (d, l) => monthName(d),
                  ),
                  onHeaderTapped: (_) async {
                    final d = await chooseDate(context, day);
                    if (d != null && mounted) select(d);
                  },
                  rowHeight: 48,
                  daysOfWeekHeight: 25,
                  calendarStyle: const CalendarStyle(
                    selectedDecoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: teal,
                    ),
                    todayDecoration: BoxDecoration(
                      color: Color(0xffcdf3e9),
                      shape: BoxShape.circle,
                    ),
                    todayTextStyle: TextStyle(
                      color: teal,
                      fontWeight: FontWeight.bold,
                    ),
                    cellMargin: EdgeInsets.fromLTRB(2, 3, 2, 9),
                  ),
                  selectedDayPredicate: (d) => isSameDay(d, day),
                  onDaySelected: (d, _) => select(d),
                  onPageChanged: select,
                  eventLoader: a.onDay,
                  calendarBuilders: CalendarBuilders(
                    markerBuilder: (context, d, events) {
                      final colors = {
                        for (final s in events)
                          if (s.active) s.kind.color,
                        if (isDouble(events)) orange,
                      };
                      return Align(
                        alignment: Alignment.bottomCenter,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final color in colors)
                              Padding(
                                padding: const EdgeInsets.all(1),
                                child: Dot(color, size: 4.5),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const Divider(height: 26),
                Wrap(
                  spacing: 11,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final k in [...Kind.values, null])
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Dot(k?.color ?? orange),
                          Text('  ${k?.title ?? 'Doblaje'}', style: label),
                        ],
                      ),
                  ],
                ),
                small,
                DataLine(
                  weekly ? 'Horas de la semana' : 'Horas del mes',
                  hours(minutes),
                  bold: true,
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
          ),
          Section(
            fmt(day, 'EEEE d MMM'),
            action: TextButton.icon(
              onPressed: () async {
                final d = await open<DateTime>(context, Editor(day));
                if (d != null && mounted) select(d);
              },
              icon: const Icon(Icons.add),
              label: const Text('Registrar'),
            ),
          ),
          Text(
            '${hours(a.onDay(day).total((s) => s.minutes))} programadas',
            style: label,
          ),
          small,
          DayList(day),
        ],
      ),
    );
  }
}
