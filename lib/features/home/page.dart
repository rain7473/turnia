import 'package:go_router/go_router.dart';

import '../../ui/shared.dart';
import '../planner/page.dart';
import '../settings/page.dart';
import '../shifts/cards.dart';
import '../shifts/list.dart';
import '../income/detail.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(controllerProvider);
    final now = ref.watch(nowProvider);
    final today = date(now), week = monday(now);
    final current = a
        .between(week, plus(week, 7))
        .where((s) => s.active && s.kind.work && monday(s.day) == week);
    final next = a
        .between(today, plus(today, 90))
        .where(
          (s) =>
              s.status == Status.pending && s.kind.work && s.start.isAfter(now),
        );
    final period = a.period(today);
    final due = a.periods.where((v) => v.balance > 0).toList();
    final pay =
        due.where((v) => !v.expected.isBefore(month(today))).firstOrNull ??
        due.firstOrNull;
    final actions = Row(
      children: [
        Expanded(
          child: PrimaryButton('Registrar', () => open(context, Editor(today))),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SecondaryButton(
            'Planificar',
            () => open(context, Planner(today)),
          ),
        ),
      ],
    );
    final greeting = now.hour < 12
        ? 'buenos días'
        : now.hour < 19
        ? 'buenas tardes'
        : 'buenas noches';
    final empty = a.onDay(today).isEmpty;
    final linkStyle = AppTypography.style(
      12,
      FontWeight.w600,
      AppColors.primary,
    );
    return AppScaffold(
      title: a.automation.name.isEmpty
          ? 'Hola, $greeting'
          : 'Hola, ${a.automation.name}',
      subtitle: fmt(today, "EEEE, d 'de' MMMM"),
      action: GlassIconButton(
        AppIcons.bell,
        'Recordatorios',
        () => open(context, const PrefsPage(2)),
      ),
      children: [
        UpcomingShiftCard(a, next.firstOrNull, today),
        if (empty) ...[gap, actions],
        const SizedBox(height: 10),
        InkWell(
          onTap: () => context.go('/calendario'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Expanded(flex: 13, child: Text('Esta semana', style: heading)),
                Expanded(
                  flex: 7,
                  child: Text('Ver calendario', style: linkStyle),
                ),
              ],
            ),
          ),
        ),
        GlassPanel(
          grouped: true,
          effect: AppGlassEffects.week,
          padding: const EdgeInsets.fromLTRB(13.5, 10, 13.5, 8),
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _WeekDayCell(
                    plus(week, i),
                    a.onDay(plus(week, i)),
                    i == today.weekday - 1,
                  ),
                ),
            ],
          ),
        ),
        InkWell(
          onTap: () => open(context, DayPage(today)),
          child: const Section('Jornadas de hoy'),
        ),
        DayList(today),
        const SizedBox(height: 12),
        Panel(
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ingresos del mes', style: label),
                    const SizedBox(height: 4),
                    Text(
                      money(period.generated, a.prefs),
                      style: AppTypography.hero,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      period.done.length == 1
                          ? '1 turno realizado'
                          : '${period.done.length} turnos realizados',
                      style: AppTypography.caption,
                      textAlign: TextAlign.center,
                    ),
                    small,
                    Text('Ver ingresos', style: linkStyle),
                  ],
                ),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          onTap: () => context.go('/ingresos'),
        ),
        if (!empty) ...[const SizedBox(height: 28), actions],
        const Section('Resumen semanal'),
        Panel(
          DataLine(
            '${current.length} jornadas',
            hours(current.total((s) => s.minutes)),
            bold: true,
          ),
          onTap: () => context.go('/calendario'),
        ),
        const Section('Próximas jornadas'),
        Panel(
          Column(
            children: [
              for (final kind in [Kind.normal, Kind.extra])
                Builder(
                  builder: (context) {
                    final s = next.where((s) => s.kind == kind).firstOrNull;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: kind.glyph.draw(size: 22, color: kind.color),
                      title: Text(kind.title, style: AppTypography.body),
                      subtitle: Text(
                        s == null
                            ? 'Sin programar'
                            : '${fmt(s.day, 'EEE d MMM')} · ${range(s.slot, a.prefs.h24)}',
                        style: label,
                      ),
                      trailing: (s == null ? AppIcons.plus : AppIcons.right)
                          .draw(size: 18),
                      onTap: () => open(
                        context,
                        s == null
                            ? Editor(today, initial: kind)
                            : DayPage(s.day),
                      ),
                    );
                  },
                ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
        ),
        Section(
          monthName(today),
          action: TextButton(
            onPressed: () => open(context, ShiftsPage(initial: today)),
            child: const Text('Ver turnos'),
          ),
        ),
        Panel(
          Column(
            children: [
              DataLine('Turnos realizados', '${period.done.length}'),
              DataLine('Pendientes', '${period.pending.length}'),
              DataLine(
                'Ingresos generados',
                money(period.generated, a.prefs),
                bold: true,
              ),
            ],
          ),
        ),
        const Section('Próximo pago estimado'),
        if (pay == null)
          const Empty('Sin cobros pendientes.')
        else
          Panel(
            Column(
              children: [
                DataLine(
                  monthName(pay.expected),
                  money(pay.balance, a.prefs),
                  bold: true,
                ),
                DataLine('Mes trabajado', monthName(pay.worked)),
              ],
            ),
            onTap: () => open(context, PeriodDetails(pay.worked)),
          ),
      ],
    );
  }
}

class UpcomingShiftCard extends StatelessWidget {
  final Agenda agenda;
  final Shift? shift;
  final DateTime today;
  const UpcomingShiftCard(this.agenda, this.shift, this.today, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = shift;
    final entries = agenda.onDay(s?.day ?? today);
    return InkWell(
      onTap: () => open(context, s == null ? Editor(today) : DayPage(s.day)),
      child: GlassPanel(
        grouped: true,
        gradient: AppGradients.hero,
        radius: AppRadius.hero,
        minHeight: AppSpacing.heroHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Flexible(
                  child: StatusBadge(
                    'PRÓXIMA JORNADA',
                    Colors.white,
                    foreground: AppColors.accent,
                    horizontal: 13,
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: (s?.kind.glyph ?? AppIcons.clock).draw(size: 29),
                ),
              ],
            ),
            small,
            Text(
              s?.kind.title ?? 'Sin próximas jornadas',
              style: AppTypography.hero,
            ),
            small,
            Text(
              s == null
                  ? 'Registrar jornada'
                  : "${s.day == today ? 'Hoy' : fmt(s.day, 'EEE d MMM')}  ·  ${range(s.slot, agenda.prefs.h24)}",
              style: AppTypography.highlight,
            ),
            const SizedBox(height: 6),
            Text(
              s == null
                  ? 'Organiza tus horarios en el calendario.'
                  : "${isDouble(entries) ? 'Doblaje · ' : ''}${hours(entries.total((e) => e.minutes))} programadas en el día",
              style: AppTypography.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekDayCell extends StatelessWidget {
  final DateTime day;
  final List<Shift> entries;
  final bool selected;
  const _WeekDayCell(this.day, this.entries, this.selected);
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => open(context, DayPage(day)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.5),
      child: Column(
        children: [
          Text('LMXJVSD'[day.weekday - 1], style: AppTypography.caption),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: CalendarDayCell(
              day,
              entries,
              selected: selected,
              strip: true,
            ),
          ),
          const SizedBox(height: 4),
          Dot(
            isDouble(entries) ? AppColors.doubleShift : Colors.transparent,
            size: 6,
          ),
        ],
      ),
    ),
  );
}

class DayPage extends ConsumerWidget {
  final DateTime day;
  const DayPage(this.day, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(controllerProvider);
    final entries = a.onDay(day);
    final extra = entries.where((s) => s.extra && s.active);
    final pending = extra.where((s) => s.status == Status.pending);
    final notes = entries.where((s) => s.note.isNotEmpty);
    void add() => open(context, Editor(day));
    Future<void> select(
      Iterable<Shift> list,
      String title,
      void Function(Shift) handle,
    ) async {
      final s = list.length == 1
          ? list.single
          : await actionSheet<Shift>(context, title, [
              for (final v in list)
                (
                  v,
                  '${v.kind.title} · ${range(v.slot, a.prefs.h24)} · ${v.status.title}',
                  v.kind.glyph,
                ),
            ]);
      if (s != null && context.mounted) handle(s);
    }

    Widget stat(String title, String value, TextStyle style) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: style),
          small,
          Text(title, style: AppTypography.caption),
        ],
      ),
    );
    return AppScaffold(
      back: true,
      navIndex: 1,
      title: 'Detalle del día',
      subtitle: fmt(day, "EEEE, d 'de' MMMM"),
      action: GlassIconButton(AppIcons.plus, 'Registrar jornada', add),
      footer: pending.isEmpty
          ? null
          : PrimaryButton(
              'Marcar turno como realizado',
              () => select(
                pending,
                'Marcar realizado',
                (s) => setShiftStatus(context, ref, s, Status.done),
              ),
            ),
      children: [
        if (isDouble(entries)) ...[
          const Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(width: 100, child: doubleBadge),
          ),
          gap,
        ],
        GlassPanel(
          grouped: true,
          minHeight: 103,
          effect: AppGlassEffects.summary,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              stat(
                'Horas programadas',
                hours(entries.total((s) => s.minutes)),
                AppTypography.title,
              ),
              const SizedBox(width: 14),
              stat(
                'Ingreso estimado',
                money(extra.total((s) => s.rate), a.prefs),
                AppTypography.style(26, FontWeight.w700, AppColors.accent),
              ),
            ],
          ),
        ),
        const Section('Jornadas'),
        DayList(day),
        if (entries.isEmpty) ...[
          gap,
          PrimaryButton('Registrar jornada', add),
        ] else ...[
          const SizedBox(height: 19),
          GlassPanel(
            grouped: true,
            minHeight: 93,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Observaciones',
                  style: AppTypography.style(13, FontWeight.w600),
                ),
                small,
                if (notes.isEmpty)
                  const Text('Sin observaciones.', style: label),
                for (final s in notes)
                  Text(
                    notes.length == 1 ? s.note : '${s.kind.title} · ${s.note}',
                    style: label,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 19),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  'Editar jornada',
                  () => select(
                    entries,
                    'Editar jornada',
                    (s) => open(context, Editor(day, existing: s)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SecondaryButton(
                  'Mover turno',
                  () => select(
                    entries,
                    'Mover turno',
                    (s) => open(context, MovePage(s)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
