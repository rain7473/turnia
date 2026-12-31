import '../../ui/shared.dart';
import 'editor.dart';
export 'editor.dart';

Future<bool> setShiftStatus(
  BuildContext context,
  WidgetRef ref,
  Shift s,
  Status status,
) => save(
  context,
  ref,
  (a, c) => a.update([s.edit(status: status)], confirmed: c),
);

class ShiftCard extends ConsumerWidget {
  final Shift s;
  final bool showDay, quickAction;
  const ShiftCard(
    this.s, {
    super.key,
    this.showDay = false,
    this.quickAction = false,
  });

  Future<void> _actions(
    BuildContext context,
    WidgetRef ref,
    Preferences p,
  ) async {
    final action = await actionSheet<String>(
      context,
      s.kind.title,
      [
        ('edit', 'Editar', AppIcons.edit),
        (
          'move',
          s.extra ? 'Mover o intercambiar' : 'Mover jornada',
          AppIcons.move,
        ),
        if (s.status != Status.done)
          ('done', 'Marcar realizado', AppIcons.check),
        if (s.status != Status.pending)
          ('pending', 'Volver a pendiente', AppIcons.repeat),
        if (s.status != Status.cancelled)
          ('cancelled', 'Cancelar jornada', AppIcons.x),
        ('history', 'Ver historial', AppIcons.clock),
        ('delete', 'Eliminar', AppIcons.trash),
      ],
      subtitle: [
        '${fmt(s.day)} · ${range(s.slot, p.h24)}',
        '${s.status.title} · ${hours(s.slot.minutes)}${s.extra ? ' · ${money(s.active ? s.rate : 0, p)}' : ''}',
        if (s.note.isNotEmpty) s.note,
      ].join('\n'),
    );
    if (!context.mounted || action == null) return;
    switch (action) {
      case 'edit':
        await open(context, Editor(s.day, existing: s));
      case 'move':
        await open(context, MovePage(s));
      case 'history':
        await open(context, HistoryPage(s.id));
      case 'delete':
        if (await confirm(
              context,
              '¿Eliminar jornada?',
              '${fmt(s.day)} · ${range(s.slot, p.h24)}',
              ok: 'Eliminar',
            ) &&
            context.mounted) {
          await save(
            context,
            ref,
            (a, c) => a.update([], remove: {s.id}, confirmed: c),
          );
        }
      default:
        await setShiftStatus(context, ref, s, Status.values.byName(action));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(controllerProvider.select((a) => a.prefs));
    final color = switch (s.status) {
      Status.done => AppColors.done,
      Status.pending => AppColors.pending,
      Status.cancelled => AppColors.danger,
    };
    final status = s.kind == Kind.normal
        ? const ['Pendiente', 'Realizada', 'Cancelada'][s.status.index]
        : s.status.title;
    final time = range(s.slot, p.h24);
    final wide =
        MediaQuery.sizeOf(context).width >=
        MediaQuery.textScalerOf(context).scale(13) * 26;
    final trail = Text(
      showDay ? compactMoney(s.active ? s.rate : 0, p) : status,
      style: showDay
          ? AppTypography.body
          : AppTypography.status.copyWith(color: color),
    );
    return GlassPanel(
      grouped: true,
      radius: showDay ? AppRadius.panel : AppRadius.row,
      effect: showDay ? AppGlassEffects.history : AppGlassEffects.row,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => _actions(context, ref, p),
        child: Container(
          constraints: BoxConstraints(
            minHeight: showDay ? 59 : AppSpacing.rowHeight,
          ),
          padding: EdgeInsets.fromLTRB(showDay ? 8 : 12, 8, 16, 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    width: showDay ? 45 : AppSpacing.iconTile,
                    constraints: BoxConstraints(
                      minHeight: showDay ? 43 : AppSpacing.iconTile,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.fill(
                        s.active ? s.kind.tint : AppColors.off,
                      ),
                      borderRadius: BorderRadius.circular(
                        showDay ? AppRadius.pill : AppRadius.tile,
                      ),
                    ),
                    child: showDay
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${s.day.day}',
                                style: AppTypography.style(17, FontWeight.w700),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  fmt(
                                    s.day,
                                    'MMM',
                                  ).replaceAll('.', '').toUpperCase(),
                                  style: AppTypography.style(
                                    10,
                                    FontWeight.w500,
                                    muted,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : s.kind.glyph.draw(size: 23),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    flex: wide ? 5 : 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.kind.title,
                          style: showDay
                              ? AppTypography.style(13, FontWeight.w600)
                              : AppTypography.body,
                        ),
                        SizedBox(height: showDay ? 5 : 6),
                        Text(
                          showDay ? '$time · $status' : time,
                          style: showDay
                              ? AppTypography.style(11, FontWeight.w500, color)
                              : AppTypography.subtitle,
                        ),
                        if (!wide) ...[small, trail],
                      ],
                    ),
                  ),
                  if (wide) ...[
                    const SizedBox(width: 4),
                    Flexible(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: showDay ? 0 : 20),
                          child: trail,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (quickAction && s.extra && s.active)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setShiftStatus(
                      context,
                      ref,
                      s,
                      s.status == Status.done ? Status.pending : Status.done,
                    ),
                    child: Text(
                      s.status == Status.pending
                          ? 'Marcar realizado'
                          : 'Revertir',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class HistoryPage extends ConsumerWidget {
  final String id;
  const HistoryPage(this.id, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(controllerProvider);
    Widget description(Shift v) => Text(
      '${fmt(v.day)} · ${range(v.slot, a.prefs.h24)}\n${v.kind.title} · ${v.status.title}${v.extra ? ' · ${money(v.rate, a.prefs)}' : ''}${v.note.isEmpty ? '' : '\n${v.note}'}',
    );
    return AppScaffold(
      back: true,
      title: 'Historial de cambios',
      children: [
        for (final c in a.history.reversed.where((v) => v.shiftId == id)) ...[
          Text(
            fmt(
              c.time.toLocal(),
              a.prefs.h24 ? 'd MMM y · HH:mm' : 'd MMM y · h:mm a',
            ),
            style: label,
          ),
          small,
          Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (c.before != null) ...[
                  description(c.before!),
                  AppIcons.chevronDown.draw(color: teal, size: 18),
                ] else
                  Text('Registro inicial', style: label),
                if (c.after != null) description(c.after!),
                if (c.reason.isNotEmpty) ...[
                  small,
                  Text(c.reason, style: label),
                ],
              ],
            ),
          ),
          gap,
        ],
      ],
    );
  }
}

class DayList extends ConsumerWidget {
  final DateTime day;
  final double spacing;
  const DayList(this.day, {super.key, this.spacing = AppSpacing.sm});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(controllerProvider);
    final list = a.onDay(day);
    final off = a.automation.offLabel(day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (off != null) ...[StatusBadge(off, AppColors.off), small],
        if (list.isEmpty) const Empty('Sin jornadas para este día.'),
        for (final s in list) ...[
          if (s != list.first) SizedBox(height: spacing),
          ShiftCard(s),
        ],
      ],
    );
  }
}

const doubleBadge = StatusBadge(
  'Doblaje',
  AppColors.doubleShift,
  foreground: AppColors.orange,
);
