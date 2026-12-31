import '../../ui/shared.dart';
import 'editor.dart';
export 'editor.dart';

class ShiftCard extends ConsumerWidget {
  final Shift s;
  final bool showDay;
  const ShiftCard(this.s, {super.key, this.showDay = false});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(controllerProvider);
    final p = a.prefs;
    final color = s.active ? s.kind.color : muted;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: color.withValues(alpha: .10),
                  child: Icon(s.kind.icon, color: color, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        showDay ? fmt(s.day, 'EEEE d MMM') : s.kind.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${s.status.title} · ${hours(s.slot.minutes)}',
                        style: label,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Acciones',
                  onSelected: (v) async {
                    switch (v) {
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
                            (a, c) =>
                                a.update([], remove: {s.id}, confirmed: c),
                          );
                        }
                      default:
                        await save(
                          context,
                          ref,
                          (a, c) => a.update([
                            s.edit(status: Status.values.byName(v)),
                          ], confirmed: c),
                        );
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Editar')),
                    PopupMenuItem(
                      value: 'move',
                      child: Text(
                        s.extra ? 'Mover o intercambiar' : 'Mover jornada',
                      ),
                    ),
                    for (final status in Status.values)
                      if (status != s.status)
                        PopupMenuItem(
                          value: status.name,
                          child: Text(
                            [
                              'Volver a pendiente',
                              'Marcar realizado',
                              'Cancelar jornada',
                            ][status.index],
                          ),
                        ),
                    const PopupMenuItem(
                      value: 'history',
                      child: Text('Ver historial'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Eliminar',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            small,
            Text(
              range(s.slot, p.h24),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            if (s.note.isNotEmpty) ...[small, Text(s.note, style: label)],
            if (s.extra)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Text(
                    money(s.active ? s.rate : 0, p),
                    style: const TextStyle(
                      color: teal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (s.active)
                    TextButton.icon(
                      onPressed: () => save(
                        context,
                        ref,
                        (a, c) => a.update([
                          s.edit(
                            status: s.status == Status.pending
                                ? Status.done
                                : Status.pending,
                          ),
                        ], confirmed: c),
                      ),
                      icon: Icon(
                        s.status == Status.pending
                            ? Icons.check_circle_outline
                            : Icons.undo,
                        size: 18,
                      ),
                      label: Text(
                        s.status == Status.pending
                            ? 'Marcar realizado'
                            : 'Revertir',
                      ),
                    ),
                ],
              ),
          ],
        ),
        onTap: () => open(context, Editor(s.day, existing: s)),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Historial de cambios')),
      body: ListView(
        padding: inset,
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
                    const Icon(Icons.arrow_downward, color: teal, size: 18),
                  ] else
                    const Text('Registro inicial', style: label),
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
      ),
    );
  }
}

class DayList extends ConsumerWidget {
  final DateTime day;
  const DayList(this.day, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(controllerProvider).onDay(day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isDouble(list))
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Dot(orange, size: 10),
                Text(
                  '  Doblaje',
                  style: TextStyle(color: orange, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        if (list.isEmpty) const Empty('Sin jornadas para este día.'),
        for (final s in list) ShiftCard(s),
      ],
    );
  }
}
