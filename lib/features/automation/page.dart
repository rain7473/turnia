import '../../ui/shared.dart';
import '../google_calendar/page.dart';

class SetupPage extends ConsumerStatefulWidget {
  final bool first;
  const SetupPage({super.key, this.first = false});
  @override
  ConsumerState<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends ConsumerState<SetupPage> {
  late final initial = ref.read(controllerProvider);
  late Automation config = initial.automation;
  late DateTime start = date(ref.read(nowProvider));
  late WorkRule? prior = config.rule(start);
  late Map<int, Slot> days = Map.of(
    prior?.days ?? {for (var i = 1; i <= 5; i++) i: initial.prefs.normal},
  );
  late bool enabled = prior?.enabled ?? true,
      holidays = prior?.holidays ?? true;
  late bool automatic = config.completed ? config.autoComplete : true;
  late bool remind = widget.first ? true : initial.prefs.extraAlert,
      pay = initial.prefs.payAlert;
  late String name = config.name,
      surname = config.surname,
      profession = config.profession,
      country = config.country;
  late String rate = decimal(initial.prefs.rate),
      currency = initial.prefs.currency,
      delay = '${initial.prefs.delay}',
      lead = '${initial.prefs.lead}';
  int step = 0, year = DateTime.now().year;
  bool busy = false;
  static const titles = [
    'Perfil personal',
    'Horario regular recurrente',
    'Feriados y días libres',
    'Configuración económica',
    'Automatización y avisos',
    'Google Calendar',
    'Revisar configuración',
  ];
  Widget field(
    String label,
    String value,
    ValueChanged<String> change, {
    bool numeric = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      key: ValueKey('$step-$label'),
      initialValue: value,
      onChanged: change,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(labelText: label),
    ),
  );
  Widget toggle(String text, bool value, ValueChanged<bool> changed) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(text),
        value: value,
        onChanged: changed,
      );
  Future<void> exception([WorkException? existing]) async {
    final d = existing?.day ?? await chooseDate(context, start);
    if (d == null || !mounted) return;
    var type = existing?.type ?? 'personal';
    var note = existing?.note ?? '';
    var slot = existing?.slot ?? initial.prefs.normal;
    final result = await showDialog<WorkException>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          scrollable: true,
          title: const Text('Excepción del día'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: type,
                items: const [
                  DropdownMenuItem(
                    value: 'personal',
                    child: Text('Día libre personal'),
                  ),
                  DropdownMenuItem(
                    value: 'institutional',
                    child: Text('Día libre institucional'),
                  ),
                  DropdownMenuItem(
                    value: 'working',
                    child: Text('Jornada excepcional'),
                  ),
                ],
                onChanged: (v) => update(() => type = v!),
              ),
              TextFormField(
                initialValue: note,
                decoration: const InputDecoration(labelText: 'Descripción'),
                onChanged: (v) => note = v,
              ),
              if (type == 'working')
                SlotEditor(
                  slot,
                  initial.prefs.h24,
                  (v) => update(() => slot = v),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Volver'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                c,
                WorkException(
                  d,
                  type,
                  note.trim(),
                  slot: type == 'working' ? slot : null,
                ),
              ),
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
    if (result != null && mounted) {
      setState(
        () => config = config.copy(
          exceptions: [...config.exceptions.where((e) => e.day != d), result],
        ),
      );
    }
  }

  Future<void> submit() async {
    if (name.trim().isEmpty) {
      setState(() => step = 0);
      toast(context, 'Indica tu nombre.');
      return;
    }
    if (start.isBefore(date(ref.read(nowProvider)))) {
      toast(context, 'Aplica el horario desde hoy o una fecha futura.');
      return;
    }
    setState(() => busy = true);
    try {
      final p = Preferences.read({
        ...initial.prefs.toJson(),
        'rate': cents(rate),
        'currency': currency.trim().toUpperCase(),
        'delay': int.tryParse(delay) ?? -1,
        'lead': int.tryParse(lead) ?? -1,
        'extraAlert': remind,
        'payAlert': pay,
      });
      DateTime from = config.autoFrom ?? ref.read(nowProvider);
      final a = ref.read(controllerProvider);
      if (automatic && !initial.automation.autoComplete) {
        from = ref.read(nowProvider);
        if (a.shifts.any(
          (s) => s.extra && s.status == Status.pending && !s.end.isAfter(from),
        )) {
          if (await confirm(
            context,
            '¿Confirmar turnos antiguos?',
            'Hay adicionales pendientes que ya finalizaron. Puedes confirmarlos ahora o conservarlos pendientes.',
            ok: 'Confirmar antiguos',
          )) {
            from = DateTime(1900);
          }
        }
      }
      if (!mounted) return;
      final next = config.copy(
        completed: true,
        name: name.trim(),
        surname: surname.trim(),
        profession: profession.trim(),
        country: country.trim(),
        autoComplete: automatic,
        autoFrom: from,
        rules: [
          ...config.rules.where((r) => r.from != start),
          WorkRule(start, Map.of(days), enabled: enabled, holidays: holidays),
        ],
      );
      next.validate();
      final conflicts = a.shifts
          .where(
            (s) =>
                s.active &&
                s.kind == Kind.normal &&
                next.offLabel(s.day) != null &&
                a.automation.offLabel(s.day) == null,
          )
          .toList();
      if (conflicts.isNotEmpty &&
          !await confirm(
            context,
            'Jornadas normales en días libres',
            'Se cancelarán ${conflicts.length} jornadas normales. Los turnos adicionales y pagos se conservarán.',
            ok: 'Cancelar normales',
          )) {
        return;
      }
      if (!mounted) return;
      if ((remind || pay) &&
          !await ref.read(controllerProvider.notifier).alerts.request()) {
        if (mounted) {
          toast(
            context,
            'Permiso de avisos no concedido. Puedes activarlo después.',
          );
        }
      }
      if (!mounted) return;
      final ok = await save(context, ref, (a, c) {
        var updated = a;
        if (conflicts.isNotEmpty) {
          updated = a.update(
            [for (final s in conflicts) s.edit(status: Status.cancelled)],
            confirmed: c,
            reason: 'Día libre configurado',
          );
        }
        return updated.copy(prefs: p, automation: next);
      });
      if (ok && mounted) {
        if (!widget.first) Navigator.pop(context);
      }
    } on Rule catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = days.values.fold(0, (v, s) => v + s.minutes);
    final content = <Widget>[
      if (step == 0) ...[
        const Text('Tu agenda funciona sin cuenta.'),
        gap,
        field('Nombre', name, (v) => name = v),
        field('Apellido (opcional)', surname, (v) => surname = v),
        field('Profesión (opcional)', profession, (v) => profession = v),
        field('País', country, (v) => country = v),
      ],
      if (step == 1) ...[
        toggle(
          'Activar horario recurrente',
          enabled,
          (v) => setState(() => enabled = v),
        ),
        SecondaryButton('Aplicar desde ${fmt(start)}', () async {
          final d = await chooseDate(context, start);
          if (d != null && mounted) setState(() => start = d);
        }),
        Text(
          '${days.length} días · ${hours(total)} por semana',
          style: heading,
        ),
        for (var i = 1; i <= 7; i++) ...[
          toggle(
            const [
              'Lunes',
              'Martes',
              'Miércoles',
              'Jueves',
              'Viernes',
              'Sábado',
              'Domingo',
            ][i - 1],
            days.containsKey(i),
            (v) => setState(() {
              if (v) {
                days[i] = initial.prefs.normal;
              } else {
                days.remove(i);
              }
            }),
          ),
          if (days.containsKey(i))
            SlotEditor(
              days[i]!,
              initial.prefs.h24,
              (v) => setState(() => days[i] = v),
            ),
        ],
        const Text(
          'Este horario se repite en todas las semanas desde la fecha indicada. Para organizar solo una semana usa Calendario → Planificar semana.',
        ),
        const Section('Vista previa semanal'),
        for (var i = 0; i < 7; i++)
          DataLine(
            fmt(plus(monday(start), i), 'EEE d'),
            days.containsKey(i + 1)
                ? range(days[i + 1]!, initial.prefs.h24)
                : 'Libre',
          ),
      ],
      if (step == 2) ...[
        toggle(
          'Feriados nacionales de Panamá',
          holidays,
          (v) => setState(() => holidays = v),
        ),
        const Text(
          'Sin jornada normal en días libres. Puedes registrar adicionales. Carnaval incluye el martes y Semana Santa el Viernes Santo. Añade otros cierres según tu institución.',
        ),
        gap,
        SecondaryButton('Agregar excepción o día libre', exception),
        for (final e in config.exceptions.where((e) => e.type != 'skipped'))
          ListTile(
            title: Text(fmt(e.day)),
            subtitle: Text('${e.type} · ${e.note}'),
            onTap: () async {
              await exception(e);
            },
            trailing: IconButton(
              tooltip: 'Quitar excepción',
              icon: AppIcons.trash.draw(),
              onPressed: () => setState(
                () => config = config.copy(
                  exceptions: config.exceptions.where((v) => v != e).toList(),
                ),
              ),
            ),
          ),
        Row(
          children: [
            IconButton(
              onPressed: year > 1900 ? () => setState(() => year--) : null,
              icon: AppIcons.left.draw(),
            ),
            Expanded(
              child: Text('Feriados $year', textAlign: TextAlign.center),
            ),
            IconButton(
              onPressed: year < 2200 ? () => setState(() => year++) : null,
              icon: AppIcons.right.draw(),
            ),
          ],
        ),
        for (final e in (panamaHolidays(
          year,
        ).entries.toList()..sort((a, b) => a.key.compareTo(b.key))))
          DataLine(fmt(e.key, 'd MMM'), e.value),
      ],
      if (step == 3) ...[
        field('Importe por turno', rate, (v) => rate = v, numeric: true),
        field('Moneda', currency, (v) => currency = v),
        field('Retraso en meses', delay, (v) => delay = v, numeric: true),
        TextButton(
          onPressed: () => setState(() => step++),
          child: const Text('Completar después'),
        ),
      ],
      if (step == 4) ...[
        toggle(
          'Confirmar turnos automáticamente',
          automatic,
          (v) => setState(() => automatic = v),
        ),
        const Text(
          'Se confirmarán al finalizar, incluidos los nocturnos. Si la app está cerrada, se actualizarán al volver a abrirla. Revertir un turno impide su reconfirmación automática.',
        ),
        toggle(
          'Recordar próximos turnos',
          remind,
          (v) => setState(() => remind = v),
        ),
        field('Anticipación en minutos', lead, (v) => lead = v, numeric: true),
        toggle('Notificaciones de pagos', pay, (v) => setState(() => pay = v)),
      ],
      if (step == 5) ...[
        const Empty(
          'La conexión es opcional. Puedes continuar sin cuenta y conectar Google Calendar después desde Ajustes.',
        ),
        gap,
        SecondaryButton(
          'Conectar o configurar Google Calendar',
          () => open(context, const GoogleCalendarPage()),
        ),
      ],
      if (step == 6) ...[
        DataLine(
          'Perfil',
          [
            name,
            surname,
            profession,
            country,
          ].where((s) => s.isNotEmpty).join(' · '),
        ),
        DataLine(
          'Horario',
          enabled ? '${days.length} días · ${hours(total)}' : 'Pausado',
        ),
        DataLine('Desde', fmt(start)),
        DataLine('Feriados', holidays ? 'Activados' : 'Desactivados'),
        DataLine('Excepciones', '${config.exceptions.length}'),
        DataLine('Tarifa', '$currency $rate'),
        DataLine('Cobro', '$delay meses'),
        DataLine(
          'Confirmación automática',
          automatic ? 'Activada' : 'Desactivada',
        ),
        DataLine('Avisos', remind ? '$lead minutos antes' : 'Desactivados'),
        DataLine('Avisos de pago', pay ? 'Activados' : 'Desactivados'),
      ],
      gap,
      if (step > 0)
        SecondaryButton('Anterior', busy ? null : () => setState(() => step--)),
      small,
      PrimaryButton(
        step == 6 ? 'Guardar configuración' : 'Continuar',
        busy
            ? null
            : step == 6
            ? submit
            : () => setState(() => step++),
      ),
    ];
    if (widget.first) {
      return AtmosphericBackground(
        child: Scaffold(
          body: AppScaffold(
            standalone: true,
            title: titles[step],
            subtitle: 'Configuración · Paso ${step + 1} de 7',
            children: content,
          ),
        ),
      );
    }
    return AppScaffold(
      back: true,
      title: titles[step],
      subtitle: 'Paso ${step + 1} de 7',
      children: content,
    );
  }
}
