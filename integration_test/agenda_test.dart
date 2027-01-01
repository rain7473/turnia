import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';
import 'package:turnia/app.dart';
import 'package:turnia/data/backup.dart';
import 'package:turnia/data/database.dart';
import 'package:turnia/features/notifications/android.dart';
import 'package:turnia/ui/shared.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android · doblaje, cobro parcial, cierre y restauración', (
    t,
  ) async {
    await initializeDateFormatting('es');
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/test-${uid()}.db');
    final db = TurniaDb.file(file);
    const initial = Agenda(prefs: Preferences(rate: 9900));
    await db.save(await db.load(), initial);
    final alerts = AndroidAlerts();
    await alerts.sync(initial);
    if (const bool.fromEnvironment('TEST_ANDROID_ALERTS')) {
      // Allow the host to grant POST_NOTIFICATIONS on this isolated test install.
      await Future<void>.delayed(const Duration(seconds: 5));
      final s = Shift(
        day: plus(DateTime.now(), 2),
        kind: Kind.extra,
        slot: const Slot(1200, 360),
        rate: 9900,
      );
      final withAlerts = initial
          .copy(prefs: const Preferences(extraAlert: true, confirmAlert: true))
          .update([s]);
      await alerts.sync(withAlerts);
      final before = await alerts.plugin.pendingNotificationRequests();
      expect(before, hasLength(3));
      final moved = withAlerts.update([s.edit(day: plus(s.day, 1))]);
      await alerts.sync(moved);
      final after = await alerts.plugin.pendingNotificationRequests();
      expect(after, hasLength(3));
      expect(
        after
            .map((n) => n.payload)
            .toSet()
            .intersection(before.map((n) => n.payload).toSet()),
        isEmpty,
      );
      await alerts.sync(moved.update([s.edit(status: Status.cancelled)]));
      expect(await alerts.plugin.pendingNotificationRequests(), isEmpty);
    }
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          controllerProvider.overrideWith(
            () => Controller(db, initial, alerts),
          ),
        ],
        child: const Turnia(),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(String text) async {
      final target = find.text(text).last;
      if (find.text(text).evaluate().isEmpty) {
        await t.scrollUntilVisible(
          find.text(text),
          250,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 6,
        );
      }
      if (target.hitTestable().evaluate().isEmpty) {
        await t.ensureVisible(target);
      }
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
    }

    await tap('Registrar');
    await tap('Doblaje');
    await tap('Guardar jornada');
    await tap('Turnos');
    await tap('Marcar realizado');
    await tap('Ingresos');
    await tap(monthName(DateTime.now()));
    await tap('Registrar pago');
    await t.enterText(find.byType(TextFormField), '19,50');
    await tap('Guardar pago');
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
    await db.close();
    final reopened = TurniaDb.file(file);
    final a = await reopened.load();
    expect(a.shifts.length, 2);
    expect(a.period(DateTime.now()).balance, 7950);
    final backup = Backup.encode(a);
    await reopened.save(a, const Agenda());
    await reopened.save(const Agenda(), Backup.decode(backup));
    expect((await reopened.load()).payments.single.amount, 1950);
    await reopened.close();
    await file.delete();
  });
}
