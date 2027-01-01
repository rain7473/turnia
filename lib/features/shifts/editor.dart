import '../../ui/shared.dart';

class Editor extends ConsumerStatefulWidget {
  final DateTime day;
  final Shift? existing;
  final Kind initial;
  const Editor(
    this.day, {
    super.key,
    this.existing,
    this.initial = Kind.normal,
  });
  @override
  ConsumerState<Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<Editor> {
  late DateTime day = widget.day;
  Shift? get old => widget.existing;
  late Kind kind = old?.kind ?? widget.initial;
  late Status status = old?.status ?? Status.pending;
  bool doubleShift = false;
  late final prefs = ref.read(controllerProvider).prefs;
  late Slot slot =
      old?.slot ?? (kind == Kind.extra ? prefs.extra : prefs.normal);
  late Slot extra = prefs.extra;
  late String note = old?.note ?? '';
  String reason = '';
  bool busy = false;
  String? correctedRate;
  int get rate => old?.extra == true ? old!.rate : prefs.rate;
  Future<void> submit() async {
    if (busy) return;
    setState(() => busy = true);
    final ok = await save(context, ref, (a, c) {
      final first = Shift(
        id: old?.id,
        day: day,
        kind: kind,
        slot: slot,
        created: old?.created,
        status: status,
        note: note.trim(),
        rate: kind == Kind.extra ? cents(correctedRate ?? decimal(rate)) : 0,
      );
      return a.update(
        [
          first,
          if (doubleShift)
            Shift(
              day: day,
              slot: extra,
              kind: Kind.extra,
              status: status,
              note: note.trim(),
              rate: rate,
            ),
        ],
        confirmed: c,
        reason: reason.trim(),
      );
    });
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, day);
    } else {
      setState(() => busy = false);
    }
  }

  void selectKind(Kind? value) {
    final next = value ?? Kind.normal;
    setState(() {
      if (kind != next) slot = next == Kind.extra ? prefs.extra : prefs.normal;
      kind = next;
      doubleShift = value == null;
    });
  }

  Future<void> moreKinds() async {
    final next = await showModalBottomSheet<Kind>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tipo de jornada', style: AppTypography.section),
              for (final k in Kind.values)
                ListTile(
                  leading: Dot(k.color, size: 12),
                  title: Text(k.title),
                  trailing: !doubleShift && kind == k
                      ? AppIcons.check.draw(color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.pop(c, k),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted && next != null) selectKind(next);
  }

  Future<void> changeDate() async {
    final selected = await chooseDate(context, day);
    if (mounted && selected != null) setState(() => day = selected);
  }

  @override
  Widget build(BuildContext context) {
    final sameDay = ref
        .watch(controllerProvider)
        .onDay(day)
        .where((s) => s.id != old?.id && s.active);
    final hasDouble =
        status != Status.cancelled &&
        (doubleShift ||
            kind == Kind.extra && sameDay.any((s) => s.kind == Kind.normal) ||
            kind == Kind.normal && sameDay.any((s) => s.extra));
    final fieldLabel = AppTypography.style(13, FontWeight.w600);
    return AppScaffold(
      back: true,
      title: old == null ? 'Nueva jornada' : 'Editar jornada',
      subtitle: fmt(
        day,
        "EEEE, d 'de' MMMM${day.year == ref.watch(nowProvider).year ? '' : ' y'}",
      ),
      onTitleTap: changeDate,
      footer: PrimaryButton(
        old == null ? 'Guardar jornada' : 'Guardar cambios',
        busy ? null : submit,
      ),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Tipo de jornada', style: fieldLabel),
            if (old == null)
              TextButton(
                onPressed: () => selectKind(null),
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                ),
                child: Text(
                  'Doblaje',
                  style: AppTypography.style(
                    12,
                    FontWeight.w600,
                    doubleShift ? AppColors.orange : AppColors.primary,
                  ),
                ),
              ),
            TextButton(
              onPressed: moreKinds,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xs,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Más',
                    style: AppTypography.style(
                      12,
                      FontWeight.w600,
                      AppColors.primary,
                    ),
                  ),
                  AppIcons.chevronDown.draw(size: 15, color: AppColors.primary),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        GlassSelector<String>(
          options: {
            Kind.normal.name: 'Normal',
            Kind.extra.name: 'Turno adicional',
            if (!kind.work) kind.name: kind.title,
            if (doubleShift) 'double': 'Doblaje',
          },
          value: doubleShift ? 'double' : kind.name,
          onChanged: (v) =>
              selectKind(v == 'double' ? null : Kind.values.byName(v)),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (doubleShift) ...[Text('Jornada normal', style: fieldLabel), small],
        _EditorTime(slot, prefs.h24, (v) => setState(() => slot = v)),
        if (doubleShift) ...[
          gap,
          Text('Turno adicional', style: fieldLabel),
          small,
          _EditorTime(extra, prefs.h24, (v) => setState(() => extra = v)),
        ],
        gap,
        Text('Estado', style: fieldLabel),
        small,
        GlassSelector<Status>(
          options: {for (final s in Status.values) s: s.title},
          value: status,
          onChanged: (v) => setState(() => status = v),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Observaciones', style: fieldLabel),
        small,
        TextFormField(
          key: const ValueKey('shift-note'),
          initialValue: note,
          maxLines: 3,
          maxLength: 2000,
          style: AppTypography.style(14, FontWeight.w500),
          decoration: const InputDecoration(
            hintText: 'Añadir una observación (opcional)',
            counterText: '',
            constraints: BoxConstraints(minHeight: 93),
          ),
          onChanged: (v) => note = v,
        ),
        if (hasDouble) ...[
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: AppColors.doubleShift.withValues(alpha: .85),
              borderRadius: BorderRadius.circular(AppRadius.tile),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Doblaje detectado',
                  style: AppTypography.style(
                    14,
                    FontWeight.w600,
                    AppColors.orange,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  doubleShift
                      ? 'Se guardarán una jornada normal y un turno adicional.'
                      : kind == Kind.extra
                      ? 'Ya tienes una jornada normal este día.'
                      : 'Ya tienes un turno adicional este día.',
                  style: AppTypography.style(
                    12,
                    FontWeight.w500,
                    AppColors.orange,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (kind == Kind.extra || doubleShift) ...[
          small,
          if (old?.extra == true)
            TextFormField(
              key: const ValueKey('shift-rate'),
              initialValue: correctedRate ?? decimal(rate),
              onChanged: (v) => correctedRate = v,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Tarifa de este turno (${prefs.currency})',
              ),
            )
          else if (rate == 0)
            Text(
              'Sin tarifa. Define el importe en Ajustes antes de guardar para contabilizarlo.',
              style: AppTypography.caption,
            )
          else
            Text(
              'Tarifa del turno · ${money(rate, prefs)}',
              style: AppTypography.caption,
            ),
        ],
        if (old != null && old!.day != day) ...[
          gap,
          TextFormField(
            key: const ValueKey('shift-reason'),
            initialValue: reason,
            decoration: const InputDecoration(
              hintText: 'Motivo del cambio (opcional)',
            ),
            onChanged: (v) => reason = v,
          ),
        ],
      ],
    );
  }
}

class _EditorTime extends StatelessWidget {
  final Slot slot;
  final bool h24;
  final ValueChanged<Slot> changed;
  const _EditorTime(this.slot, this.h24, this.changed);

  // The end time is the source of truth. Ask for it instead of storing a
  // separate switch state that could disagree with the duration.
  Future<void> setOvernight(BuildContext context, bool overnight) async {
    if ((overnight && slot.start == 0) || (!overnight && slot.start == 1439)) {
      toast(context, 'Ajusta primero la hora de entrada.');
      return;
    }
    final suggested = overnight ? 0 : 1439;
    final end = await showTimePicker(
      initialEntryMode: TimePickerEntryMode.input,
      context: context,
      initialTime: TimeOfDay(hour: suggested ~/ 60, minute: suggested % 60),
      helpText: overnight ? 'Salida del día siguiente' : 'Salida del mismo día',
    );
    if (end == null || !context.mounted) return;
    final minutes = end.hour * 60 + end.minute;
    if (minutes == slot.start || (minutes < slot.start) != overnight) {
      toast(
        context,
        overnight
            ? 'La salida debe ser anterior a la entrada en el reloj.'
            : 'Elige una hora posterior a la entrada.',
      );
      return;
    }
    changed(Slot(slot.start, minutes));
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SlotEditor(slot, h24, changed, showDuration: false),
      const SizedBox(height: 10),
      GlassPanel(
        grouped: true,
        radius: AppRadius.tile,
        minHeight: 54,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            AppIcons.clock.draw(size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Duración programada', style: AppTypography.subtitle),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .37,
              ),
              child: Text(
                hours(slot.minutes),
                textAlign: TextAlign.end,
                style: AppTypography.style(17, FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
      small,
      Row(
        children: [
          Expanded(
            child: Text(
              'Finaliza al día siguiente',
              style: AppTypography.style(14, FontWeight.w500),
            ),
          ),
          Switch(
            value: slot.overnight,
            onChanged: (v) => setOvernight(context, v),
          ),
        ],
      ),
    ],
  );
}

class MovePage extends ConsumerStatefulWidget {
  final Shift shift;
  const MovePage(this.shift, {super.key});
  @override
  ConsumerState<MovePage> createState() => _MovePageState();
}

class _MovePageState extends ConsumerState<MovePage> {
  Shift get s => widget.shift;
  late DateTime target = s.day;
  Shift? other;
  String reason = '';

  late Slot slot = s.slot;
  bool busy = false;
  Future<void> exchange(Agenda a) async {
    final choices = a.shifts
        .where((v) => v.extra && v.active && v.day != s.day)
        .toList();
    if (choices.isEmpty) {
      toast(context, 'No hay otros turnos activos en fechas distintas.');
      return;
    }
    final selected = await showModalBottomSheet<Shift>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Intercambiar fechas', style: AppTypography.section),
            small,
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: choices.length,
                itemBuilder: (_, i) {
                  final item = choices[i];
                  return ListTile(
                    title: Text(fmt(item.day)),
                    subtitle: Text(range(item.slot, a.prefs.h24)),
                    trailing: AppIcons.repeat.draw(size: 18),
                    onTap: () => Navigator.pop(c, item),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      other = selected;
      target = selected.day;
    });
  }

  Future<void> submit() async {
    if (busy) return;
    if (other == null && target == s.day) {
      toast(context, 'Selecciona una fecha diferente.');
      return;
    }
    setState(() => busy = true);
    final ok = await save(
      context,
      ref,
      (a, c) => other == null
          ? a.update(
              [s.edit(day: target, slot: slot)],
              reason: reason.trim(),
              confirmed: c,
            )
          : a.swap(s.edit(slot: slot), other!, reason.trim(), confirmed: c),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final swappable = s.extra && s.active;
    return AppScaffold(
      back: true,
      title: s.extra ? 'Mover turno' : 'Mover jornada',
      subtitle: 'Selecciona la fecha y el horario nuevos',
      footer: PrimaryButton(
        other == null ? 'Confirmar cambio' : 'Intercambiar fechas',
        busy ? null : submit,
      ),
      children: [
        GlassPanel(
          grouped: true,
          radius: AppRadius.panel,
          minHeight: 76,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.kind.title, style: AppTypography.body),
                    small,
                    Text(
                      '${fmt(s.day, "EEE d MMM y")} · ${range(s.slot, a.prefs.h24)}',
                      style: AppTypography.subtitle,
                    ),
                    if (s.note.isNotEmpty)
                      Text(s.note, style: AppTypography.caption),
                  ],
                ),
              ),
              if (swappable)
                IconButton(
                  tooltip: 'Intercambiar fechas',
                  onPressed: () => exchange(a),
                  icon: AppIcons.repeat.draw(),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Nueva fecha', style: AppTypography.style(13, FontWeight.w600)),
        small,
        MonthGrid(
          day: target,
          onSelected: (d) => setState(() {
            target = date(d);
            other = null;
          }),
          compact: true,
          preview: s,
          shifts: a.shifts,
        ),
        if (other != null) ...[
          small,
          Text(
            'El turno del ${fmt(other!.day)} pasará al ${fmt(s.day)}.',
            style: AppTypography.subtitle,
          ),
          TextButton(
            onPressed: () => setState(() {
              target = s.day;
              other = null;
            }),
            child: const Text('Quitar intercambio'),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        SlotEditor(
          slot,
          a.prefs.h24,
          (v) => setState(() => slot = v),
          showDuration: false,
        ),
        if (slot.overnight)
          Text('Finaliza al día siguiente', style: AppTypography.caption),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          initialValue: reason,
          onChanged: (v) => reason = v,
          decoration: const InputDecoration(
            hintText: 'Motivo del cambio (opcional)',
            constraints: BoxConstraints(minHeight: 57),
          ),
        ),
        gap,
        Text(
          'Se actualizarán el calendario y los recordatorios.',
          style: AppTypography.caption,
        ),
        const SizedBox(height: 26),
      ],
    );
  }
}
