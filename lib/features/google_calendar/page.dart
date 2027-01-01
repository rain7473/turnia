import '../../data/database.dart';
import '../../ui/shared.dart';
import 'domain.dart';
import 'service.dart';
import 'store.dart';

class GoogleCalendarPage extends ConsumerStatefulWidget {
  const GoogleCalendarPage({super.key});
  @override
  ConsumerState<GoogleCalendarPage> createState() => _GoogleCalendarPageState();
}

class _GoogleCalendarPageState extends ConsumerState<GoogleCalendarPage> {
  CalendarConfig config = const CalendarConfig();
  List<Json> rows = [];
  bool busy = true;
  String? error;
  final zone = TextEditingController();
  TurniaDb get db {
    final store = ref.read(controllerProvider.notifier).store;
    check(
      store is TurniaDb,
      'Google Calendar necesita la base SQLite del dispositivo.',
    );
    return store as TurniaDb;
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    zone.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final c = await db.calendarConfig();
      final events = await db.calendarRows(c);
      if (mounted) {
        setState(() {
          config = c;
          rows = events;
          zone.text = c.zone;
          error = null;
          busy = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = calendarError(e);
          busy = false;
        });
      }
    }
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() => busy = true);
    String? failure;
    try {
      await task();
    } catch (e) {
      failure = calendarError(e);
    }
    await load();
    if (failure != null && mounted) setState(() => error = failure);
  }

  Future<void> configure(CalendarConfig c) => run(() async {
    await db.configureCalendar(c);
    await GoogleCalendarSync(db).drain(force: true);
  });
  Future<void> disconnect() async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Desconectar Google Calendar'),
        content: const Text(
          'Tus datos en SQLite se conservarán. Puedes mantener los eventos de Google o eliminar exclusivamente los creados por Turnia. El calendario no se eliminará.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Volver'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Conservar eventos'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Eliminar eventos de Turnia'),
          ),
        ],
      ),
    );
    if (remove == null || !mounted) return;
    if (remove &&
        !await confirm(
          context,
          '¿Eliminar los eventos de Turnia de Google?',
          'Esta operación requiere conexión. No se eliminarán eventos personales ni se borrará el calendario. Los conflictos externos deben resolverse primero.',
          ok: 'Eliminar y desconectar',
        )) {
      return;
    }
    if (!mounted) return;
    await run(() => GoogleCalendarSync(db).disconnect(deleteEvents: remove));
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
    back: true,
    title: 'Google Calendar',
    subtitle: 'Conexión opcional · Turnia → Google',
    children: [
      const Panel(
        Text(
          'Tu agenda local funciona sin cuenta y sin internet. Solo se envían las fechas, horas y tipos elegidos a un calendario independiente llamado Turnia. No se envían fotografías, notas ni importes.',
        ),
      ),
      gap,
      if (busy) const LinearProgressIndicator(),
      if (error != null) Panel(Text(error!)),
      DataLine(
        'Estado',
        config.enabled ? 'Cuenta conectada' : 'Sin sincronización',
      ),
      if (config.email.isNotEmpty)
        DataLine(
          config.enabled ? 'Cuenta' : 'Última cuenta utilizada',
          config.email,
        ),
      if (config.calendar.isNotEmpty) ...[
        const DataLine('Calendario', 'Turnia'),
        SelectableText(config.calendar, style: label),
      ],
      DataLine(
        'Última sincronización completa',
        config.lastSync == null
            ? 'Todavía no realizada'
            : fmt(config.lastSync!.toLocal(), 'd MMM y HH:mm'),
      ),
      DataLine(
        'Operaciones pendientes',
        '${rows.where((r) => r['status'] != 'synced').length}',
      ),
      if (config.error.isNotEmpty) Panel(Text(config.error)),
      const Section('Elementos a sincronizar'),
      for (final e in calendarCategories.entries)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(e.value),
          value: config.categories.contains(e.key),
          onChanged: busy
              ? null
              : (v) => configure(
                  config.copy(
                    categories: {...config.categories}
                      ..removeWhere((k) => !v && k == e.key)
                      ..addAll(v ? [e.key] : []),
                  ),
                ),
        ),
      const Text(
        'En días con doblaje, ambos horarios siguen la opción Doblajes. Cambiar las categorías elimina los eventos de Turnia que dejen de estar seleccionados.',
      ),
      gap,
      DropdownButtonFormField<int>(
        key: ValueKey(config.horizon),
        initialValue: config.horizon,
        decoration: const InputDecoration(
          labelText: 'Horizonte del horario recurrente',
        ),
        items: [
          for (final n in {
            7,
            30,
            90,
            180,
            366,
            config.horizon,
          }.toList()..sort())
            DropdownMenuItem(value: n, child: Text('$n días')),
        ],
        onChanged: busy ? null : (v) => configure(config.copy(horizon: v!)),
      ),
      gap,
      TextField(
        controller: zone,
        enabled: !busy,
        decoration: const InputDecoration(
          labelText: 'Zona horaria del horario (IANA)',
          helperText: 'Por ejemplo, America/Panama. Se conserva al viajar.',
        ),
      ),
      SecondaryButton(
        'Guardar zona horaria',
        busy ? null : () => configure(config.copy(zone: zone.text.trim())),
      ),
      gap,
      PrimaryButton(
        config.enabled ? 'Renovar autorización' : 'Conectar Google Calendar',
        busy ? null : () => run(() => GoogleCalendarSync(db).connect()),
      ),
      if (config.enabled) ...[
        gap,
        SecondaryButton(
          'Sincronizar ahora',
          busy
              ? null
              : () => run(() => GoogleCalendarSync(db).drain(force: true)),
        ),
        gap,
        SecondaryButton('Desconectar cuenta', busy ? null : disconnect),
      ],
      const Section('Pendientes y conflictos'),
      if (rows.every((r) => r['status'] == 'synced'))
        const Text('No hay operaciones pendientes.'),
      for (final row in rows.where((r) => r['status'] != 'synced')) ...[
        gap,
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(row['local'] as String, style: heading),
              Text(
                row['desired'] == null
                    ? 'Eliminar evento propio'
                    : 'Crear o actualizar jornada',
              ),
              if ((row['error'] as String).isNotEmpty)
                Text(row['error'] as String),
              Text('Intentos: ${row['attempts']}'),
              if (row['status'] == 'conflict')
                TextButton(
                  onPressed: busy || !config.enabled
                      ? null
                      : () async {
                          if (!await confirm(
                            context,
                            '¿Aplicar la versión de Turnia?',
                            'Se reemplazarán los cambios externos de este evento por los datos locales, o se recreará si fue eliminado. Para conservar la edición de Google, vuelve a la agenda y corrige la jornada antes de resolver.',
                          )) {
                            return;
                          }
                          if (mounted) {
                            await run(
                              () => GoogleCalendarSync(db).useLocal(row),
                            );
                          }
                        },
                  child: const Text('Resolver con los datos locales'),
                ),
            ],
          ),
        ),
      ],
      gap,
      const Text(
        'La conexión requiere configurar el cliente OAuth Android en Google Cloud. Un error de autorización no afecta tu agenda local.',
      ),
    ],
  );
}
