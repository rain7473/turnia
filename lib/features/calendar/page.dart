import '../../ui/shared.dart';
import '../home/page.dart';
import '../planner/page.dart';
import '../shifts/cards.dart';
import '../photo_import/page.dart';

class CalendarPage extends ConsumerStatefulWidget {
  final bool initialWeekly;
  const CalendarPage({super.key, this.initialWeekly = false});
  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  late DateTime day = date(ref.read(nowProvider));
  late bool weekly = widget.initialWeekly;
  void select(DateTime d) {
    if (mounted && d.year >= 1900 && d.year <= 2200) {
      setState(() => day = date(d));
    }
  }

  Future<void> launch(Widget page) async {
    final result = await open<DateTime>(context, page);
    if (result != null) select(result);
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final first = weekly ? monday(day) : month(day),
        last = weekly ? plus(monday(day), 7) : month(day, 1);
    final shifts = a
        .between(first, last)
        .where((s) => !s.day.isBefore(first) && s.day.isBefore(last))
        .toList();
    final entries = a.onDay(day);
    final today = date(ref.watch(nowProvider));
    final plan = SecondaryButton(
      'Planificar semana',
      () => launch(Planner(day)),
    );
    void details() => open(context, DayPage(day));
    final period = '${fmt(first, "d MMM")} – ${fmt(plus(last, -1), "d MMM")}';
    return AppScaffold(
      title: 'Calendario',
      subtitle: weekly ? period : 'Organiza tus jornadas',
      onTitleTap: () async {
        final d = await chooseDate(context, day);
        if (d != null) select(d);
      },
      action: GlassIconButton(
        AppIcons.plus,
        'Registrar jornada',
        () => launch(Editor(day)),
      ),
      children: [
        SecondaryButton(
          'Importar horario desde foto',
          () => open(context, const PhotoImportPage()),
        ),
        small,
        GlassSelector<bool>(
          options: const {true: 'Semana', false: 'Mes'},
          value: weekly,
          onChanged: (v) => setState(() => weekly = v),
        ),
        gap,
        if (weekly) ...[
          _WeeklySummary(shifts),
          GestureDetector(
            onHorizontalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0).abs() > 70) {
                select(plus(day, d.primaryVelocity! < 0 ? 7 : -7));
              }
            },
            child: Column(
              children: [
                for (var i = 0; i < 7; i++)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 1 : 3),
                    child: _WeeklyScheduleRow(
                      plus(first, i),
                      a.onDay(plus(first, i)),
                      a.prefs.h24,
                    ),
                  ),
              ],
            ),
          ),
          gap,
          plan,
          small,
          Row(
            children: [
              IconButton(
                tooltip: 'Semana anterior',
                onPressed: () => select(plus(day, -7)),
                icon: AppIcons.left.draw(size: 18),
              ),
              Expanded(
                child: TextButton(
                  onPressed: () => select(today),
                  child: const Text('Hoy'),
                ),
              ),
              IconButton(
                tooltip: 'Semana siguiente',
                onPressed: () => select(plus(day, 7)),
                icon: AppIcons.right.draw(size: 18),
              ),
            ],
          ),
        ] else ...[
          MonthGrid(
            day: day,
            onSelected: select,
            shifts: shifts,
            onOpen: details,
          ),
          small,
          _CalendarLegend(shifts),
          InkWell(
            onTap: details,
            child: Section(
              fmt(day, 'EEEE d'),
              action: isDouble(entries)
                  ? const SizedBox(width: 92, child: doubleBadge)
                  : AppIcons.right.draw(size: 18),
            ),
          ),
          DayList(day, spacing: 0),
          DataLine(
            'Horas del mes',
            hours(shifts.total((s) => s.minutes)),
            bold: true,
          ),
          DataLine('Horas del día', hours(entries.total((s) => s.minutes))),
          small,
          SecondaryButton('Ver detalle del día', details),
          small,
          plan,
        ],
      ],
    );
  }
}

class _CalendarLegend extends StatelessWidget {
  final List<Shift> shifts;
  const _CalendarLegend(this.shifts);
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns =
          box.maxWidth >= MediaQuery.textScalerOf(context).scale(11) * 24
          ? 4
          : 2;
      return Wrap(
        runSpacing: 8,
        children: [
          for (final item in [
            ('Normal', Kind.normal.color),
            ('Turno', Kind.extra.color),
            ('Doblaje', AppColors.doubleMark),
            ('Libre', Kind.off.color),
            for (final k in [Kind.sick, Kind.vacation])
              if (shifts.any((s) => s.kind == k && s.active))
                (k.title, k.color),
          ])
            SizedBox(
              width: box.maxWidth / columns,
              child: Row(
                children: [
                  Dot(item.$2),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      item.$1,
                      style: AppTypography.style(11, FontWeight.w500, muted),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _WeeklySummary extends StatelessWidget {
  final List<Shift> shifts;
  const _WeeklySummary(this.shifts);
  @override
  Widget build(BuildContext context) {
    final normal = shifts
        .where((s) => s.kind == Kind.normal)
        .total((s) => s.minutes);
    final extra = shifts.where((s) => s.extra).total((s) => s.minutes);
    Widget pill(String text, Color color) => Expanded(
      child: Container(
        alignment: Alignment.center,
        constraints: const BoxConstraints(minHeight: 38),
        decoration: BoxDecoration(
          color: AppColors.fill(color),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        padding: const EdgeInsets.all(5),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppTypography.style(12, FontWeight.w600),
        ),
      ),
    );
    return Row(
      children: [
        pill('${hours(normal)} normal', AppColors.normal),
        const SizedBox(width: 6),
        pill('${hours(extra)} turno', AppColors.extra),
        const SizedBox(width: 6),
        pill('${hours(normal + extra)} total', AppColors.white),
      ],
    );
  }
}

class _WeeklyScheduleRow extends StatelessWidget {
  final DateTime day;
  final List<Shift> entries;
  final bool h24;
  const _WeeklyScheduleRow(this.day, this.entries, this.h24);
  @override
  Widget build(BuildContext context) {
    final list = entries.where((s) => s.active && s.kind != Kind.off).toList();
    Widget block(Shift s) => Container(
      constraints: const BoxConstraints(minHeight: 42),
      decoration: BoxDecoration(
        color: AppColors.fill(s.kind.tint),
        borderRadius: BorderRadius.circular(AppRadius.cell),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            s.extra
                ? 'Turno'
                : s.kind == Kind.normal
                ? 'Normal'
                : s.kind.title,
            style: AppTypography.status,
          ),
          if (s.kind.work) ...[
            const SizedBox(height: 3),
            Text(
              range(s.slot, h24),
              style: AppTypography.style(10, FontWeight.w500, muted),
            ),
          ],
        ],
      ),
    );
    return GlassPanel(
      grouped: true,
      effect: AppGlassEffects.day,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => open(context, DayPage(day)),
        child: Container(
          constraints: const BoxConstraints(minHeight: 61),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: Column(
                  children: [
                    Text(
                      fmt(day, 'EEE').replaceAll('.', ''),
                      style: AppTypography.style(11, FontWeight.w500, muted),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${day.day}',
                      style: AppTypography.style(18, FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    if (list.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Text(
                          'Libre',
                          style: AppTypography.style(
                            14,
                            FontWeight.w500,
                            muted,
                          ),
                        ),
                      );
                    }
                    if (list.length == 2 &&
                        h24 &&
                        box.maxWidth >=
                            MediaQuery.textScalerOf(context).scale(10) * 20) {
                      return Row(
                        children: [
                          Expanded(flex: 6, child: block(list.first)),
                          const SizedBox(width: 5),
                          Expanded(flex: 5, child: block(list.last)),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final s in list) ...[
                          if (s != list.first) small,
                          block(s),
                        ],
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              AppIcons.right.draw(size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
