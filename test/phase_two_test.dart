import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:turnia/features/home/page.dart';
import 'package:turnia/features/shifts/cards.dart';
import 'package:turnia/main.dart' show TurniaStartup;
import 'package:turnia/ui/shared.dart';

import 'widget_test.dart' show start, tap;

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets('Carga y reintento al fallar la lectura de la agenda', (t) async {
    final attempt = Completer<Widget>();
    var calls = 0;
    await t.pumpWidget(
      TurniaStartup(
        load: () => ++calls == 1
            ? attempt.future
            : Future.value(const SizedBox(key: Key('loaded'))),
      ),
    );
    await t.pump();
    expect(find.text('Abriendo la agenda…'), findsOneWidget);
    attempt.completeError(StateError('Sin acceso'));
    await t.pumpAndSettle();
    expect(find.textContaining('No se pudo abrir la agenda.'), findsOneWidget);
    await tap(t, 'Reintentar');
    expect(calls, 2);
    expect(find.byKey(const Key('loaded')), findsOneWidget);
  });

  testWidgets(
    'Movimiento, motivo, historial y cancelación sin duplicar el ingreso',
    (t) async {
      final day = date(DateTime.now());
      final to = DateTime(day.year, day.month, day.day == 1 ? 2 : 1);
      final s = Shift(
        day: day,
        kind: Kind.extra,
        slot: const Slot(900, 1380),
        rate: 9789,
        status: Status.done,
      );
      final service = await start(t, const Agenda().update([s]));
      await tap(t, 'Turnos');
      await t.tap(find.byType(ShiftCard));
      await t.pumpAndSettle();
      await tap(t, 'Mover o intercambiar');
      final cell = find
          .byWidgetPredicate((w) => w is CalendarDayCell && w.day.day == to.day)
          .hitTestable();
      await t.tap(cell);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField), 'Cambio de guardia');
      await tap(t, 'Confirmar cambio');
      expect(service.data.shifts.single.id, s.id);
      expect(service.data.shifts.single.day, to);
      expect(service.data.period(day).generated, 9789);
      await t.tap(find.byType(ShiftCard));
      await t.pumpAndSettle();
      await tap(t, 'Ver historial');
      expect(find.text('Cambio de guardia'), findsOneWidget);
      await t.tap(find.byTooltip('Volver'));
      await t.pumpAndSettle();
      await t.tap(find.byType(ShiftCard));
      await t.pumpAndSettle();
      await tap(t, 'Cancelar jornada');
      expect(service.data.period(day).generated, 0);
      expect(service.data.period(day).projected, 0);
      await tap(t, 'Cancelados');
      expect(find.byType(ShiftCard), findsOneWidget);
    },
  );

  testWidgets(
    'Barra de navegación en el detalle y regreso a las ramas originales',
    (t) async {
      await start(t);
      await tap(t, 'Jornadas de hoy');
      expect(find.byType(DayPage), findsOneWidget);
      await tap(t, 'Ingresos');
      expect(find.byType(DayPage), findsNothing);
      expect(find.text('Ingresos generados por mes'), findsOneWidget);
      await tap(t, 'Ingresos generados por mes');
      expect(find.text('Ingresos cobrados por mes'), findsOneWidget);
      await tap(t, 'Inicio');
      expect(find.byType(HomePage), findsOneWidget);
      await tap(t, 'Ver calendario');
      await tap(t, 'Semana');
      await tap(t, 'Turnos');
      await tap(t, 'Calendario');
      await t.scrollUntilVisible(
        find.text('Planificar semana'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Planificar semana'), findsOneWidget);
    },
  );

  testWidgets('Ausencias accesibles desde Más y avisos desde Inicio', (
    t,
  ) async {
    final service = await start(t);
    await tap(t, 'Registrar');
    await tap(t, 'Más');
    await tap(t, 'Vacaciones');
    await tap(t, 'Guardar jornada');
    expect(service.data.shifts.single.kind, Kind.vacation);
    expect(service.data.shifts.single.minutes, 0);
    await t.tap(find.byTooltip('Recordatorios'));
    await t.pumpAndSettle();
    expect(find.text('Guardar ajustes'), findsOneWidget);
  });
}
