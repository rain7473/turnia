import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:turnia/core/agenda.dart';
import 'package:turnia/features/notifications/android.dart';
import 'package:turnia/features/notifications/widget.dart';
import 'package:home_widget/home_widget.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Actualización nativa y prueba programada local', (t) async {
    await initializeDateFormatting('es');
    final alerts = AndroidAlerts();
    final day = DateTime.now().add(const Duration(days: 2));
    final s = Shift(
      day: date(day),
      slot: const Slot(420, 900),
      kind: Kind.extra,
    );
    final a = const Agenda().update([s]);
    await alerts.sync(a);
    await updateTurniaWidget(a);
    expect(await HomeWidget.getWidgetData<String>('day'), keyDate(s.day));
    // Host grants permission to this disposable emulator install.
    await Future<void>.delayed(const Duration(seconds:5));
    if (await alerts.android.areNotificationsEnabled() != true) {
      throw StateError('Permiso requerido en el emulador de pruebas');
    }
    await alerts.plugin.zonedSchedule(
      id: 2147483646,
      title: 'Turnia · Prueba con app cerrada',
      body: 'Notificación local offline',
      scheduledDate: tz.TZDateTime.now(tz.local)
          .add(const Duration(minutes: 1)),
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
    expect(
      (await alerts.plugin.pendingNotificationRequests()).any(
        (r) => r.id == 2147483646,
      ),
      true,
    );
  });
}
