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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(old == null ? 'Registrar jornada' : 'Editar jornada'),
    ),
    body: ListView(
      padding: inset,
      children: [
        Panel(
          Row(
            children: [
              const Icon(Icons.today_outlined, color: teal),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  fmt(day, 'EEEE d MMMM y'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.edit_calendar_outlined, size: 20),
            ],
          ),
          onTap: () async {
            final d = await chooseDate(context, day);
            if (d != null) setState(() => day = d);
          },
        ),
        const Section('Tipo de jornada'),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final k in Kind.values)
              ChoiceChip(
                showCheckmark: false,
                avatar: Dot(k.color, size: 10),
                label: Text(k.title),
                selected: !doubleShift && kind == k,
                onSelected: (_) => setState(() {
                  kind = k;
                  doubleShift = false;
                  slot = k == Kind.extra ? prefs.extra : prefs.normal;
                }),
              ),
            if (old == null)
              ChoiceChip(
                showCheckmark: false,
                avatar: const Dot(orange, size: 10),
                label: const Text('Doblaje'),
                selected: doubleShift,
                onSelected: (_) => setState(() {
                  doubleShift = true;
                  kind = Kind.normal;
                  slot = prefs.normal;
                }),
              ),
          ],
        ),
        Section(doubleShift ? 'Jornada normal' : 'Horario'),
        SlotEditor(slot, prefs.h24, (v) => setState(() => slot = v)),
        if (doubleShift) ...[
          const Section('Turno adicional'),
          SlotEditor(extra, prefs.h24, (v) => setState(() => extra = v)),
        ],
        if (kind == Kind.extra || doubleShift) ...[
          gap,
          if (old?.extra == true)
            TextFormField(
              initialValue: correctedRate ?? decimal(rate),
              onChanged: (v) => correctedRate = v,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Tarifa de este turno (${prefs.currency})',
              ),
            )
          else
            DataLine('Tarifa del turno', money(rate, prefs), bold: true),
          if (rate == 0 && old?.extra != true)
            const Text(
              'Sin tarifa. Define el importe en Ajustes antes de guardar para contabilizarlo.',
              style: label,
            ),
        ],
        gap,
        DropdownButtonFormField<Status>(
          initialValue: status,
          decoration: const InputDecoration(labelText: 'Estado'),
          items: [
            for (final s in Status.values)
              DropdownMenuItem(value: s, child: Text(s.title)),
          ],
          onChanged: (s) => setState(() => status = s!),
        ),
        gap,
        TextFormField(
          initialValue: note,
          maxLines: 3,
          maxLength: 2000,
          decoration: const InputDecoration(
            labelText: 'Observaciones (opcional)',
            alignLabelWithHint: true,
            counterText: '',
          ),
          onChanged: (v) => note = v,
        ),
        if (old != null && old!.day != day) ...[
          gap,
          TextField(
            decoration: const InputDecoration(
              labelText: 'Motivo del cambio (opcional)',
            ),
            onChanged: (v) => reason = v,
          ),
        ],
        gap,
        FilledButton(
          onPressed: busy ? null : submit,
          child: Text(old == null ? 'Guardar jornada' : 'Guardar cambios'),
        ),
      ],
    ),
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
  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final choices = a.shifts.where(
      (v) => v.extra && v.active && v.day != s.day,
    );
    return Scaffold(
      appBar: AppBar(title: Text(s.extra ? 'Mover turno' : 'Mover jornada')),
      body: ListView(
        padding: inset,
        children: [
          Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fmt(s.day), style: heading),
                small,
                Text(range(s.slot, a.prefs.h24)),
              ],
            ),
          ),
          const Section('Nueva fecha'),
          Panel(
            Row(
              children: [
                Expanded(child: Text(fmt(other?.day ?? target))),
                const Icon(Icons.calendar_month, color: teal),
              ],
            ),
            onTap: () async {
              final d = await chooseDate(context, target);
              if (d != null) {
                setState(() {
                  target = d;
                  other = null;
                });
              }
            },
          ),
          if (s.extra && s.active) ...[
            const Section('Intercambiar fechas'),
            if (choices.isEmpty)
              const Text(
                'No hay otros turnos activos en fechas distintas.',
                style: label,
              )
            else
              DropdownButtonFormField<Shift>(
                key: ValueKey(other?.id),
                initialValue: other,
                isExpanded: true,
                hint: const Text('Elegir otro turno'),
                items: [
                  for (final v in choices)
                    DropdownMenuItem(
                      value: v,
                      child: Text(
                        '${fmt(v.day)} · ${range(v.slot, a.prefs.h24)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => other = v),
              ),
            if (other != null)
              TextButton(
                onPressed: () => setState(() => other = null),
                child: const Text('Quitar intercambio'),
              ),
          ],
          gap,
          TextField(
            onChanged: (v) => reason = v,
            decoration: const InputDecoration(labelText: 'Motivo (opcional)'),
          ),
          gap,
          FilledButton(
            onPressed: () async {
              if (other == null && target == s.day) {
                toast(context, 'Selecciona una fecha diferente.');
                return;
              }
              final ok = await save(
                context,
                ref,
                (a, c) => other == null
                    ? a.update(
                        [s.edit(day: target)],
                        reason: reason,
                        confirmed: c,
                      )
                    : a.swap(s, other!, reason, confirmed: c),
              );
              if (ok && context.mounted) Navigator.pop(context);
            },
            child: Text(
              other == null ? 'Guardar nueva fecha' : 'Intercambiar fechas',
            ),
          ),
        ],
      ),
    );
  }
}
