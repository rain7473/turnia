import '../../ui/shared.dart';
import '../automation/page.dart';

class Planner extends ConsumerStatefulWidget {
  final DateTime initial;
  final WeekPlan? plan;
  const Planner(this.initial, {super.key, this.plan});
  @override
  ConsumerState<Planner> createState() => _PlannerState();
}

class _PlannerState extends ConsumerState<Planner> {
  late DateTime week = monday(widget.initial);
  late List<PatternDay> days = widget.plan != null
      ? List.of(widget.plan!.days)
      : [
          for (var i = 0; i < 7; i++)
            for (final s in ref.read(controllerProvider).onDay(plus(week, i)))
              if (s.id.startsWith('regular-')) PatternDay(i, s.kind, s.slot),
        ];
  late String name = widget.plan?.name ?? '';
  final drafts = <DateTime, List<PatternDay>>{};
  final names = <DateTime, String>{};
  void changeWeek(DateTime value) {
    drafts[week] = List.of(days);
    names[week] = name;
    setState(() {
      week = monday(value);
      days = List.of(
        drafts[week] ??
            [
              for (var i = 0; i < 7; i++)
                for (final s
                    in ref.read(controllerProvider).onDay(plus(week, i)))
                  if (s.id.startsWith('regular-'))
                    PatternDay(i, s.kind, s.slot),
            ],
      );
      name = names[week] ?? '';
    });
  }

  WeekPlan get draft => WeekPlan(name, days);
  Future<void> saveTemplate() async {
    final text = await showDialog<String>(
      context: context,
      builder: (c) {
        var value = name;
        return AlertDialog(
          scrollable: true,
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
      setState(() => name = text);
      toast(context, 'Plantilla guardada.');
    }
  }

  bool busy = false;
  Future<void> submit() async {
    if (busy) return;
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
    setState(() => busy = true);
    final ok = await save(context, ref, (a, c) {
      var config = a.automation;
      for (var i = 0; i < 7; i++) {
        final d = plus(week, i);
        if (config.regular(d) != null &&
            !additions.any((s) => s.day == d && s.kind == Kind.normal)) {
          config = config.copy(
            exceptions: [
              ...config.exceptions.where((e) => e.day != d),
              WorkException(d, 'skipped', 'Descanso de esta semana'),
            ],
          );
        }
      }
      for (final normal in additions.where((s) => s.kind == Kind.normal)) {
        config = config.copy(
          exceptions: [
            ...config.exceptions.where((e) => e.day != normal.day),
            WorkException(
              normal.day,
              'working',
              'Planificación de esta semana',
              slot: normal.slot,
            ),
          ],
        );
      }
      return a
          .copy(automation: config)
          .update(
            additions,
            remove: overlaps.map((s) => s.id).toSet(),
            reason: 'Planificación semanal',
            confirmed: c,
          );
    });
    if (!mounted) return;
    if (ok) {
      toast(context, 'Semana guardada.');
      Navigator.pop(context, week);
    } else {
      setState(() => busy = false);
    }
  }

  Future<void> chooseWeek() async {
    final d = await chooseDate(context, week);
    if (d != null && mounted) changeWeek(d);
  }

  void copyPrevious(Agenda a) {
    final prior = WeekPlan.copy(plus(week, -7), a.shifts);
    if (prior.days.isEmpty) {
      toast(context, 'La semana anterior no tiene jornadas activas.');
      return;
    }
    setState(() {
      days = prior.days;
      name = '';
    });
  }

  Future<void> showTemplates(Agenda a) async {
    final selection = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Horarios y plantillas', style: AppTypography.section),
              small,
              ListTile(
                leading: AppIcons.clock.draw(size: 20),
                title: const Text('Aplicar horarios habituales'),
                subtitle: const Text(
                  'Restablece las horas de los días seleccionados.',
                ),
                onTap: () => Navigator.pop(c, 'defaults'),
              ),
              ListTile(
                leading: AppIcons.copy.draw(size: 20),
                title: const Text('Copiar anterior'),
                onTap: () => Navigator.pop(c, 'copy'),
              ),
              ListTile(
                leading: AppIcons.bookmark.draw(size: 20),
                title: const Text('Guardar como plantilla'),
                onTap: () => Navigator.pop(c, 'save'),
              ),
              for (var i = 0; i < a.plans.length; i++)
                ListTile(
                  leading: AppIcons.calendar.draw(size: 20),
                  title: Text(a.plans[i].name),
                  subtitle: Text(hours(a.plans[i].minutes)),
                  onTap: () => Navigator.pop(c, '$i'),
                ),
              if (a.plans.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    'Sin plantillas guardadas',
                    style: AppTypography.subtitle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (selection == null || !mounted) return;
    switch (selection) {
      case 'defaults':
        setState(
          () => days = [
            for (final item in days)
              PatternDay(
                item.index,
                item.kind,
                item.kind == Kind.extra ? a.prefs.extra : a.prefs.normal,
              ),
          ],
        );
      case 'copy':
        copyPrevious(a);
      case 'save':
        await saveTemplate();
      default:
        final plan = a.plans[int.parse(selection)];
        setState(() {
          days = List.of(plan.days);
          name = plan.name;
        });
    }
  }

  void toggle(int i, Kind k, Preferences p) {
    setState(() {
      if (days.any((d) => d.kind == k && d.index == i)) {
        days.removeWhere((d) => d.kind == k && d.index == i);
      } else {
        days.add(PatternDay(i, k, k == Kind.extra ? p.extra : p.normal));
      }
    });
  }

  Future<void> editDay(int index, Agenda a) async {
    final d = plus(week, index);
    final current = days.where((v) => v.index == index).toList();
    final previous = a.onDay(d);
    final p = a.prefs;
    final selected = await showModalBottomSheet<List<PatternDay>>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(fmt(d, 'EEEE d MMMM'), style: AppTypography.section),
                if (previous.isNotEmpty) ...[
                  gap,
                  Text('Jornadas registradas', style: AppTypography.body),
                  for (final v in previous)
                    Text(
                      '${v.kind.title} · ${range(v.slot, p.h24)} · ${v.status.title}',
                      style: AppTypography.caption,
                    ),
                ],
                for (final k in [Kind.normal, Kind.extra]) ...[
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(k.title),
                    value: current.any((v) => v.kind == k),
                    onChanged: (active) => refresh(() {
                      if (active == true) {
                        current.add(
                          PatternDay(
                            index,
                            k,
                            k == Kind.extra ? p.extra : p.normal,
                          ),
                        );
                      } else {
                        current.removeWhere((v) => v.kind == k);
                      }
                    }),
                  ),
                  for (final item in current.where((v) => v.kind == k)) ...[
                    small,
                    SlotEditor(
                      item.slot,
                      p.h24,
                      (value) => refresh(
                        () => current[current.indexOf(item)] = PatternDay(
                          index,
                          k,
                          value,
                        ),
                      ),
                    ),
                  ],
                ],
                gap,
                PrimaryButton(
                  'Aplicar al día',
                  () => Navigator.pop(c, current),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      days.removeWhere((v) => v.index == index);
      days.addAll(selected);
    });
  }

  Widget columnHeader(Kind k, Preferences p) {
    final next = List.generate(
      7,
      (i) => i,
    ).where((i) => !days.any((s) => s.index == i && s.kind == k)).firstOrNull;
    final text = k == Kind.normal ? 'Normal' : 'Turno';
    final content = Text(
      text,
      textAlign: TextAlign.center,
      style: AppTypography.caption,
    );
    if (next == null) return content;
    return Tooltip(
      message:
          'Añadir ${k.title.toLowerCase()} el ${fmt(plus(week, next), "EEEE d")}',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.cell),
        onTap: () => toggle(next, k, p),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: content,
        ),
      ),
    );
  }

  Widget cell(int index, Kind k, Agenda a) {
    final normal = k == Kind.normal;
    final entries = days.where((d) => d.kind == k && d.index == index);
    final selected = entries.isNotEmpty;
    final color = normal ? AppColors.done : AppColors.pending;
    final total = hours(entries.total((v) => v.slot.minutes));
    final dayName = fmt(plus(week, index), 'EEEE d');
    return Semantics(
      button: true,
      selected: selected,
      label: '$dayName, ${k.title}${selected ? ", $total" : ""}',
      child: Tooltip(
        message: 'Mantén pulsado para editar el horario',
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.cell),
          onTap: () => toggle(index, k, a.prefs),
          onLongPress: () => editDay(index, a),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Container(
              constraints: const BoxConstraints(minHeight: 34),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.xs,
                horizontal: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.fill(
                  selected
                      ? (normal ? AppColors.normal : AppColors.extra)
                      : AppColors.off,
                ),
                borderRadius: BorderRadius.circular(AppRadius.cell),
              ),
              child: selected
                  ? Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xs,
                      children: [
                        AppIcons.check.draw(size: 14, color: color),
                        Text(
                          total,
                          style: AppTypography.style(
                            12,
                            FontWeight.w600,
                            color,
                          ),
                        ),
                      ],
                    )
                  : Text('—', style: AppTypography.caption),
            ),
          ),
        ),
      ),
    );
  }

  Widget dayRow(int i, Agenda a) {
    final d = plus(week, i);
    final count = a.onDay(d).length;
    final doubleShift =
        days.where((v) => v.index == i).map((v) => v.kind).toSet().length == 2;
    final dayName = fmt(d, 'EEE d').replaceAll('.', '');
    return GlassPanel(
      grouped: true,
      effect: AppGlassEffects.day,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      minHeight: 52,
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Tooltip(
              message: 'Editar horarios',
              child: InkWell(
                onTap: () => editDay(i, a),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.centerLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dayName,
                        style: AppTypography.style(14, FontWeight.w600),
                      ),
                      if (count > 0)
                        Text(
                          '$count en agenda',
                          style: AppTypography.style(
                            10,
                            FontWeight.w500,
                            AppColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(flex: 5, child: cell(i, Kind.normal, a)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(flex: 5, child: cell(i, Kind.extra, a)),
          SizedBox(
            width: 32,
            child: InkWell(
              onTap: () => editDay(i, a),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.centerRight,
                child: doubleShift
                    ? Semantics(
                        label: 'Doblaje',
                        child: const Dot(AppColors.orange),
                      )
                    : AppIcons.right.draw(size: 14, color: AppColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final p = a.prefs;
    final normals = days.where((v) => v.kind == Kind.normal).length;
    final extras = days.length - normals;
    final total = hours(draft.minutes);
    return AppScaffold(
      title: 'Planificar semana',
      back: true,
      subtitle: '${fmt(week, "d MMM")} – ${fmt(plus(week, 6), "d MMM")}',
      onTitleTap: chooseWeek,
      action: GlassIconButton(
        AppIcons.repeat,
        'Copiar semana anterior',
        () => copyPrevious(a),
      ),
      children: [
        Text(
          'Los cambios se guardan solo en esta semana. Cada semana tiene su propia selección.',
          style: AppTypography.caption,
        ),
        small,
        SecondaryButton(
          'Configurar horario regular recurrente',
          () => open(context, const SetupPage()),
        ),
        gap,
        Panel(
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Horarios y plantillas' : name,
                      style: AppTypography.style(13, FontWeight.w600),
                    ),
                    small,
                    Text(
                      'Normal ${range(p.normal, p.h24)}  ·  Turno ${range(p.extra, p.h24)}',
                      style: AppTypography.style(
                        11,
                        FontWeight.w500,
                        AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              AppIcons.right.draw(size: 17),
            ],
          ),
          onTap: () => showTemplates(a),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text('Día', style: AppTypography.caption),
              ),
              Expanded(flex: 5, child: columnHeader(Kind.normal, p)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(flex: 5, child: columnHeader(Kind.extra, p)),
              const SizedBox(width: 32),
            ],
          ),
        ),
        for (var i = 0; i < 7; i++) ...[
          if (i != 0) const SizedBox(height: 7),
          dayRow(i, a),
        ],
        const SizedBox(height: 18),
        GlassPanel(
          grouped: true,
          effect: AppGlassEffects.summary,
          minHeight: 52,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$normals ${normals == 1 ? "normal" : "normales"} · $extras ${extras == 1 ? "turno" : "turnos"}',
                  style: AppTypography.subtitle,
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .33,
                ),
                child: Text(
                  total,
                  textAlign: TextAlign.end,
                  style: AppTypography.style(17, FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        if (p.rate == 0 && extras > 0) ...[
          small,
          Text(
            'La tarifa es cero. Configúrala en Ajustes antes de guardar para contabilizar ingresos.',
            style: AppTypography.caption,
          ),
        ],
        const SizedBox(height: 29),
        PrimaryButton('Guardar semana · $total', busy ? null : submit),
        const SizedBox(height: 26),
        Row(
          children: [
            IconButton(
              tooltip: 'Semana anterior',
              onPressed: week.year <= 1900 && week.month == 1 && week.day <= 7
                  ? null
                  : () => changeWeek(plus(week, -7)),
              icon: AppIcons.left.draw(size: 18),
            ),
            Expanded(
              child: TextButton(
                onPressed: saveTemplate,
                child: const Text('Guardar como plantilla'),
              ),
            ),
            IconButton(
              tooltip: 'Semana siguiente',
              onPressed: plus(week, 7).year > 2200
                  ? null
                  : () => changeWeek(plus(week, 7)),
              icon: AppIcons.right.draw(size: 18),
            ),
          ],
        ),
        Text(
          'Toca un día para personalizar sus horarios. Selecciona ambas franjas para un doblaje.',
          style: AppTypography.caption,
        ),
      ],
    );
  }
}
