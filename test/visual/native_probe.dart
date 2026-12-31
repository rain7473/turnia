import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:turnia/app.dart';
import 'package:turnia/ui/shared.dart';
import 'package:turnia/features/notifications/android.dart';
import 'package:timezone/timezone.dart' as tz;

import 'demo.dart' show DemoMemory;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  final a = const Agenda(prefs: Preferences(appearance: 'dark'));
  final memory = DemoMemory(a);
  final alerts = AndroidAlerts();
  await alerts.sync(a);
  await alerts.plugin.zonedSchedule(
    id: 2147483646,
    title: 'Turnia · prueba offline',
    body: 'Prueba con la app en segundo plano',
    scheduledDate: tz.TZDateTime.now(tz.local).add(const Duration(minutes: 1)),
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'test',
        'Pruebas de Turnia',
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );
  runApp(
    ProviderScope(
      overrides: [
        controllerProvider.overrideWith(() => Controller(memory, a, memory)),
      ],
      child: const Turnia(),
    ),
  );
}
