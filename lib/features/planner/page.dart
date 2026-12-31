import '../../ui/shared.dart';

class Planner extends ConsumerStatefulWidget {
  final DateTime initial;
  final WeekPlan? plan;
  const Planner(this.initial, {super.key, this.plan});
  @override
  ConsumerState<Planner> createState() => _PlannerState();
}

class _PlannerState extends ConsumerState<Planner> {
  late DateTime week = monday(widget.initial);
  late List<PatternDay> days = [...?widget.plan?.days];
  late String name = widget.plan?.name ?? '';
  WeekPlan get draft => WeekPlan(name, days);
  Future<void> saveTemplate() async {
    final text = await showDialog<String>(
      context: context,
      builder: (c) {
        var value = name;
        return AlertDialog(
          title: const Text('Guardar plantilla'),
          content: TextFormField(
            initialValue: value,
            onChanged: (v) => value = v,
            decoration: const InputDecoration(labelText: 'Nombre'),
            maxLength: 60,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Volver'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, value.trim()),
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
    if (!mounted || text == null) return;
    if (ref.read(controllerProvider).plans.any((v) => v.name == text) &&
        !await confirm(context, '¿Reemplazar plantilla?', text)) {
      return;
    }
    if (!mounted) return;
    final ok = await save(
      context,
      ref,
      (a, c) => a.savePlan(WeekPlan(text, List.of(days))),
    );
    if (ok && mounted) {
      name = text;
      toast(context, 'Plantilla guardada.');
    }
  }

  Future<void> submit() async {
    final a = ref.read(controllerProvider);
    final additions = draft.apply(week, a.prefs.rate);
    final List<Shift> overlaps;
    try {
      overlaps = a.conflictsFor(additions);
    } on Rule catch (e) {
      toast(context, e.message);
      return;
    }
    if (overlaps.isNotEmpty) {
      final detail = overlaps
          .map(
            (s) =>
                '${fmt(s.day)} · ${s.kind.title}\n${range(s.slot, a.prefs.h24)} · ${s.status.title}',
          )
          .join('\n\n');
      if (!await confirm(
        context,
        '¿Reemplazar ${overlaps.length} jornadas?',
        'Se eliminarán solo estas jornadas que coinciden con el nuevo horario.\n\n$detail',
        ok: 'Reemplazar',
      )) {
        return;
      }
    }
    if (!mounted) return;
    final ok = await save(
      context,
      ref,
      (a, c) => a.update(
        additions,
        remove: overlaps.map((s) => s.id).toSet(),
        reason: 'Planificación semanal',
        confirmed: c,
      ),
    );
    if (ok && mounted) {
      toast(context, 'Semana guardada.');
      Navigator.pop(context, week);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final p = a.prefs;
    void toggle(int i, Kind k) {
      setState(() {
        if (days.any((d) => d.kind == k && d.index == i)) {
          days.removeWhere((d) => d.kind == k && d.index == i);
        } else {
          days.add(PatternDay(i, k, k == Kind.extra ? p.extra : p.normal));
        }
      });
    }

    Widget dayCard(int i) {
      final selected = days.where((d) => d.index == i).toList();
      final d = plus(week, i);
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(fmt(d, 'EEEE d'), style: heading)),
                  if (selected.map((s) => s.kind).toSet().length == 2)
                    const Text(
                      'Doblaje',
                      style: TextStyle(
                        color: orange,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              if (a.onDay(d).isNotEmpty)
                Text('${a.onDay(d).length} registros existentes', style: label),
              Wrap(
                spacing: 10,
                children: [
                  for (final k in [Kind.normal, Kind.extra])
                    FilterChip(
                      selected: selected.any((s) => s.kind == k),
                      label: Text(k == Kind.normal ? 'Normal' : 'Adicional'),
                      avatar: Dot(k.color),
                      onSelected: (_) => toggle(i, k),
                    ),
                ],
              ),
              for (final item in selected) ...[
                small,
                Text(item.kind.title, style: label),
                small,
                SlotEditor(
                  item.slot,
                  p.h24,
                  (v) => setState(
                    () =>
                        days[days.indexOf(item)] = PatternDay(i, item.kind, v),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Planificar semana'),
        actions: [
          IconButton(
            tooltip: 'Guardar plantilla',
            onPressed: saveTemplate,
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: submit,
            child: Text('Guardar semana · ${hours(draft.minutes)}'),
          ),
        ),
      ),
      body: ListView(
        padding: inset,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() => week = plus(week, -7)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: TextButton(
                  onPressed: () async {
                    final d = await chooseDate(context, week);
                    if (d != null) setState(() => week = monday(d));
                  },
                  child: Text(
                    '${fmt(week, 'd MMM')} – ${fmt(plus(week, 6), 'd MMM y')}',
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(() => week = plus(week, 7)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () {
                  final prior = WeekPlan.copy(plus(week, -7), a.shifts);
                  if (prior.days.isEmpty) {
                    toast(
                      context,
                      'La semana anterior no tiene jornadas activas.',
                    );
                    return;
                  }
                  setState(() => days = prior.days);
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copiar anterior'),
              ),
              PopupMenuButton<WeekPlan>(
                tooltip: 'Aplicar plantilla',
                onSelected: (v) => setState(() {
                  days = List.of(v.days);
                  name = v.name;
                }),
                itemBuilder: (_) => [
                  for (final v in a.plans)
                    PopupMenuItem(value: v, child: Text(v.name)),
                  if (a.plans.isEmpty)
                    const PopupMenuItem(
                      enabled: false,
                      child: Text('Sin plantillas guardadas'),
                    ),
                ],
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Plantillas ▾',
                    style: TextStyle(color: teal, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
          const Text(
            'Selecciona ambos horarios para un doblaje. Cada selección usa tus horarios habituales.',
            style: label,
          ),
          gap,
          if (p.rate == 0 && days.any((day) => day.kind == Kind.extra))
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'La tarifa actual es cero. Configúrala en Ajustes antes de guardar para contabilizar ingresos.',
                style: label,
              ),
            ),
          for (var i = 0; i < 7; i++) dayCard(i),
          OutlinedButton.icon(
            onPressed: saveTemplate,
            icon: const Icon(Icons.bookmark_add_outlined),
            label: const Text('Guardar como plantilla'),
          ),
        ],
      ),
    );
  }
}
