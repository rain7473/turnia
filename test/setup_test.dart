import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:turnia/app.dart';
import 'package:turnia/features/automation/page.dart';
import 'package:turnia/ui/shared.dart';

import 'widget_test.dart' show Memory, tap;

void main() {
  setUpAll(() => initializeDateFormatting('es'));
  testWidgets(
    'Asistente completo, configuración y regreso a pasos anteriores',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final service = Memory();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            controllerProvider.overrideWith(
              () => Controller(service, const Agenda(), service),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: Turnia.delegates,
            locale: const Locale('es', 'PA'),
            supportedLocales: const [Locale('es', 'PA')],
            home: const SetupPage(first: true),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField).first, 'Ana');
      await tap(t, 'Continuar');
      expect(find.textContaining('5 días'), findsOneWidget);
      await tap(t, 'Continuar');
      await tap(t, 'Continuar');
      await tap(t, 'Completar después');
      await tap(t, 'Continuar');
      expect(
        find.text('Conectar o configurar Google Calendar'),
        findsOneWidget,
      );
      await tap(t, 'Continuar');
      await tap(t, 'Anterior');
      await tap(t, 'Continuar');
      await tap(t, 'Guardar configuración');
      expect(service.data.automation.name, 'Ana');
      expect(service.data.automation.completed, true);
      expect(service.data.automation.rules.single.days.length, 5);
      expect(service.data.shifts, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
}
