import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:turnia/app.dart';
import 'package:turnia/ui/shared.dart';
import 'package:turnia/features/notifications/settings.dart';
import 'package:turnia/features/automation/page.dart';
import 'package:turnia/features/planner/page.dart';

import 'widget_test.dart' show start, tap, Memory;

void main() {
  setUpAll(() => initializeDateFormatting('es'));
  testWidgets(
    'Cambiar apariencia dentro de avisos mantiene claves de Material válidas',
    (t) async {
      await start(t);
      await tap(t, 'Ajustes');
      await tap(t, 'Apariencia y notificaciones');
      for (final mode in ['Oscuro', 'Claro', 'Automático', 'Oscuro', 'Claro']) {
        await tap(t, mode);
        await t.pump(const Duration(milliseconds: 50));
        await t.pumpAndSettle();
        final pos = t
            .state<ScrollableState>(find.byType(Scrollable).last)
            .position;
        for (var i = 0; i < 5; i++) {
          pos.jumpTo((pos.pixels + 220).clamp(0, pos.maxScrollExtent));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
        pos.jumpTo(0);
        await t.pumpAndSettle();
      }
      expect(find.byType(NativeSettings), findsOneWidget);
    },
  );
  testWidgets('Onboarding respeta barra Android de tres botones', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 32, bottom: 48);
    addTearDown(t.view.reset);
    final m = Memory();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          controllerProvider.overrideWith(
            () => Controller(m, const Agenda(), m),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: Turnia.delegates,
          home: const SetupPage(first: true),
        ),
      ),
    );
    await t.pumpAndSettle();
    final pos = t
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    pos.jumpTo(pos.maxScrollExtent);
    await t.pumpAndSettle();
    expect(
      t.getBottomRight(find.widgetWithText(PrimaryButton, 'Continuar')).dy,
      lessThanOrEqualTo(844 - 48),
    );
  });
  testWidgets(
    'Guardar una semana conserva las reglas generales y deja excepciones fechadas',
    (t) async {
      final day = monday(date(DateTime.now()));
      final config = Automation(
        completed: true,
        rules: [
          WorkRule(day, {
            for (var i = 1; i <= 5; i++) i: const Slot(420, 900),
          }, holidays: false),
        ],
      );
      final m = await start(t, Agenda(automation: config));
      await tap(t, 'Planificar');
      final planner = t.state(find.byType(Planner)) as dynamic;
      planner.toggle(0, Kind.normal, m.data.prefs);
      await t.pumpAndSettle();
      await tap(t, 'Guardar semana · 32 h');
      expect(m.data.automation.rules.single.days.length, 5);
      expect(m.data.onDay(day), isEmpty);
      expect(m.data.onDay(plus(day, 7)).single.kind, Kind.normal);
    },
  );
  testWidgets(
    'Cambiar semana separa borradores y selector horario inicia en entrada numérica',
    (t) async {
      await start(t);
      await tap(t, 'Planificar');
      await t.tap(find.text('Normal').first);
      await t.pumpAndSettle();
      final next = find.byTooltip('Semana siguiente');
      await t.scrollUntilVisible(
        next,
        250,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 12,
      );
      await Scrollable.ensureVisible(t.element(next), alignment: .5);
      await t.pumpAndSettle();
      await t.tap(next);
      await t.pumpAndSettle();
      expect(find.text('Guardar semana · 0 h'), findsOneWidget);
      final previous = find.byTooltip('Semana anterior');
      await t.scrollUntilVisible(
        previous,
        250,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 12,
      );
      await Scrollable.ensureVisible(t.element(previous), alignment: .5);
      await t.pumpAndSettle();
      await t.tap(previous);
      await t.pumpAndSettle();
      expect(find.text('Guardar semana · 8 h'), findsOneWidget);
      t
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Volver'));
      await t.pumpAndSettle();
      await tap(t, 'Registrar');
      await t.tap(find.text('Entrada'));
      await t.pumpAndSettle();
      final picker = t.widget<TimePickerDialog>(find.byType(TimePickerDialog));
      expect(picker.initialEntryMode, TimePickerEntryMode.input);
    },
  );
}
