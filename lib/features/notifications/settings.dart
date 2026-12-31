import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../ui/shared.dart';
import '../automation/background.dart';
import 'android.dart';
import 'reminders.dart';

class NativeSettings extends ConsumerStatefulWidget {
  const NativeSettings({super.key});
  @override
  ConsumerState<NativeSettings> createState() => _NativeSettingsState();
}

class _NativeSettingsState extends ConsumerState<NativeSettings> {
  final alerts = AndroidAlerts();
  String diagnostics = 'Consultando permisos…';
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      await alerts.sync(ref.read(controllerProvider));
      final enabled = await alerts.android.areNotificationsEnabled();
      final exact = await alerts.android.canScheduleExactNotifications();
      final next = reminders(
        ref.read(controllerProvider),
        DateTime.now(),
      ).firstOrNull;
      if (mounted) {
        setState(
          () => diagnostics =
              'Permiso · $enabled\nAlarmas exactas disponibles · $exact\nPróximo aviso · ${next?.at ?? 'Ninguno'}\nAlarmas inexactas. Android puede retrasarlas.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => diagnostics = 'Revisa el permiso de notificaciones en Android.',
        );
      }
    }
  }

  Future<void> write(String key, Object value) async {
    await save(
      context,
      ref,
      (a, c) =>
          a.copy(prefs: Preferences.read({...a.prefs.toJson(), key: value})),
    );
    await refresh();
  }

  Future<void> test(bool delayed) async {
    if (!await alerts.request()) return;
    final details = const NotificationDetails(
      android: AndroidNotificationDetails(
        'test',
        'Pruebas de Turnia',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    if (delayed) {
      await alerts.plugin.zonedSchedule(
        id: 2147483646,
        title: 'Prueba de Turnia',
        body: 'El recordatorio local funciona con la app cerrada.',
        scheduledDate: tz.TZDateTime.now(tz.local)
            .add(const Duration(minutes: 1)),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } else {
      await alerts.plugin.show(
        id: 2147483646,
        title: 'Prueba de Turnia',
        body: 'Notificación local de prueba.',
        notificationDetails: details,
      );
    }
    if (mounted) {
      toast(
        context,
        delayed
            ? 'Programada para dentro de un minuto. Android puede retrasarla.'
            : 'Notificación enviada.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(controllerProvider).prefs;
    Widget options(String title, String key, List<int> values) => Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: heading),
          for (final n in {
            ...[1440, 720, 120, 60, 30, 15],
            ...values,
          }.toList()..sort((a, b) => b.compareTo(a)))
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                n >= 60 && n % 60 == 0
                    ? '${n ~/ 60} horas antes'
                    : '$n minutos antes',
              ),
              value: values.contains(n),
              onChanged: (v) => write(
                key,
                v == true
                    ? [...values, n]
                    : values.where((v) => v != n).toList(),
              ),
            ),
          TextButton(
            onPressed: () async {
              var value = '';
              final n = await showDialog<int>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Anticipación personalizada'),
                  content: TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Minutos (0–10080)',
                    ),
                    onChanged: (v) => value = v,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c, int.tryParse(value)),
                      child: const Text('Agregar'),
                    ),
                  ],
                ),
              );
              if (n != null && n >= 0 && n <= 10080) {
                await write(key, {...values, n}.toList());
              }
            },
            child: const Text('Personalizar'),
          ),
        ],
      ),
    );
    return AppScaffold(
      back: true,
      title: 'Apariencia y avisos',
      children: [
        GlassSelector<String>(
          options: const {
            'light': 'Claro',
            'dark': 'Oscuro',
            'system': 'Automático',
          },
          value: p.appearance,
          onChanged: (v) => write('appearance', v),
        ),
        const Section('Recordatorios'),
        SwitchListTile(
          title: const Text('Jornadas normales'),
          value: p.normalAlert,
          onChanged: (v) => write('normalAlert', v),
        ),
        options('Jornadas normales', 'normalLeads', p.normalLeads),
        gap,
        SwitchListTile(
          title: const Text('Turnos adicionales'),
          value: p.extraAlert,
          onChanged: (v) => write('extraAlert', v),
        ),
        options('Turnos adicionales', 'extraLeads', p.extraLeads),
        gap,
        SwitchListTile(
          title: const Text('Pagos'),
          value: p.payAlert,
          onChanged: (v) => write('payAlert', v),
        ),
        options('Pagos', 'paymentLeads', p.paymentLeads),
        const Section('Diagnóstico'),
        Panel(Text(diagnostics)),
        SecondaryButton(
          'Ajustes de notificaciones de Android',
          () => automationChannel.invokeMethod<void>('notificationSettings'),
        ),
        SecondaryButton('Actualizar diagnóstico', refresh),
        PrimaryButton('Enviar notificación de prueba', () => test(false)),
        gap,
        SecondaryButton('Programar prueba en un minuto', () => test(true)),
        const Text(
          'La detención forzada desde Ajustes de Android impide las tareas y avisos hasta volver a abrir Turnia.',
        ),
      ],
    );
  }
}
