import '../../ui/shared.dart';
import 'cards.dart';

class ShiftsPage extends ConsumerStatefulWidget {
  final DateTime? initial;
  final Status? initialFilter;
  const ShiftsPage({super.key, this.initial, this.initialFilter});
  @override
  ConsumerState<ShiftsPage> createState() => _ShiftsPageState();
}

class _ShiftsPageState extends ConsumerState<ShiftsPage> {
  late DateTime current = month(widget.initial ?? ref.read(nowProvider));
  late Status? filter = widget.initialFilter;

  Future<void> register() async {
    final today = date(ref.read(nowProvider));
    final d = await open<DateTime>(
      context,
      Editor(month(today) == current ? today : current, initial: Kind.extra),
    );
    if (d != null && mounted) {
      setState(() {
        current = month(d);
        filter = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final period = a.period(current);
    final minutes = period.done.total((s) => s.minutes);
    final n = period.done.length;
    final list = period.shifts
        .where((s) => filter == null || s.status == filter)
        .toList();
    return AppScaffold(
      back: widget.initial != null,
      title: 'Mis turnos',
      subtitle: 'Consulta y gestiona tus turnos',
      action: GlassIconButton(AppIcons.plus, 'Registrar turno', register),
      children: [
        GlassSelector<Status?>(
          options: {
            Status.done: 'Realizados',
            Status.pending: 'Pendientes',
            if (period.cancelled > 0 || filter == Status.cancelled)
              Status.cancelled: 'Cancelados',
            null: 'Todos',
          },
          value: filter,
          onChanged: (v) => setState(() => filter = v),
        ),
        const SizedBox(height: 12),
        GlassPanel(
          grouped: true,
          padding: EdgeInsets.zero,
          minHeight: 49,
          effect: AppGlassEffects.chart,
          child: MonthPicker(current, (d) => setState(() => current = d)),
        ),
        const SizedBox(height: 12),
        GlassPanel(
          grouped: true,
          effect: AppGlassEffects.summary,
          minHeight: 73,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          child: Row(
            children: [
              Expanded(
                flex: 7,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n == 1 ? '1 turno realizado' : '$n turnos realizados',
                      style: AppTypography.style(14, FontWeight.w600),
                    ),
                    small,
                    Text(
                      minutes % 60 == 0
                          ? '${minutes ~/ 60} horas'
                          : hours(minutes),
                      style: AppTypography.subtitle,
                    ),
                    if (filter != Status.done) ...[
                      small,
                      Text(
                        '${period.pending.length} pendientes · ${period.cancelled} cancelados',
                        style: AppTypography.caption,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: Text(
                  compactMoney(period.generated, a.prefs),
                  textAlign: TextAlign.center,
                  style: AppTypography.hero.copyWith(color: AppColors.accent),
                ),
              ),
            ],
          ),
        ),
        gap,
        if (list.isEmpty)
          const Empty('No hay turnos adicionales para esta selección.'),
        for (final s in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ShiftCard(s, showDay: true, quickAction: filter == null),
          ),
      ],
    );
  }
}
