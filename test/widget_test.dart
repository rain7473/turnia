import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:turnia/ui/shared.dart';
import 'package:turnia/app.dart';
import 'package:turnia/data/database.dart';
import 'package:turnia/features/notifications/reminders.dart';
import 'package:turnia/features/shifts/editor.dart';

class Memory implements Store, Alerts {
  Agenda data;
  Memory([this.data = const Agenda()]);
  int calls = 0;
  @override
  Future<Agenda> load() async => data;
  @override
  Future<void> save(Agenda previous, Agenda next) async {
    data = next;
  }

  @override
  Future<bool> request() async => true;
  @override
  Future<void> sync(Agenda agenda) async {
    calls++;
  }
}

Future<Memory> start(WidgetTester t, [Agenda a = const Agenda()]) async {
  final service = Memory(a);
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(360, 780);
  addTearDown(() {
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
  });
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        controllerProvider.overrideWith(() => Controller(service, a, service)),
      ],
      child: const Turnia(),
    ),
  );
  await t.pumpAndSettle();
  return service;
}

Future<void> tap(WidgetTester t, String text) async {
  final target = find.text(text).last;
  if (find.text(text).evaluate().isEmpty) {
    await t.scrollUntilVisible(
      find.text(text),
      250,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 6,
    );
  }
  if (target.hitTestable().evaluate().isEmpty) await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es'));
  testWidgets('Inicio vacío, vistas del calendario y estadísticas sin datos', (
    t,
  ) async {
    await start(t);
    expect(find.text('Sin jornadas para este día.'), findsOneWidget);
    await tap(t, 'Calendario');
    await tap(t, 'Semana');
    await tap(t, 'Mes');
    await tap(t, 'Turnos');
    expect(find.text('Mis turnos'), findsOneWidget);
    await tap(t, 'Ingresos');
    await tap(t, '12 m');
    await tap(t, 'Turnos realizados');
    expect(find.text('Sin actividad en este intervalo'), findsOneWidget);
    await tap(t, 'Ajustes');
    await t.scrollUntilVisible(
      find.text('Crear copia de seguridad'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Crear copia de seguridad'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Doblaje, confirmación, alertas y reversión', (t) async {
    final service = await start(
      t,
      const Agenda(prefs: Preferences(rate: 2500)),
    );
    await tap(t, 'Registrar');
    await tap(t, 'Doblaje');
    await tap(t, 'Guardar jornada');
    expect(find.byType(Editor), findsNothing);
    expect(service.data.shifts.length, 2);
    expect(service.calls, 2);
    await tap(t, 'Turnos');
    await tap(t, 'Marcar realizado');
    expect(service.data.period(DateTime.now()).generated, 2500);
    await tap(t, 'Revertir');
    expect(service.data.period(DateTime.now()).generated, 0);
    expect(service.calls, 4);
  });
  testWidgets(
    'El filtro de mes permite elegir año y mes sin introducir un día',
    (t) async {
      await start(t);
      await tap(t, 'Turnos');
      await tap(t, monthName(DateTime.now()));
      expect(find.text('Mes y año'), findsOneWidget);
      await tap(t, 'Feb');
      expect(
        find.text(monthName(DateTime(DateTime.now().year, 2))),
        findsOneWidget,
      );
    },
  );

  testWidgets('Tarifa inválida no se persiste', (t) async {
    final m = await start(t);
    await tap(t, 'Ajustes');
    await tap(t, 'Tarifa y cobros');
    await t.enterText(find.byType(TextFormField).first, '12.400');
    await tap(t, 'Guardar ajustes');
    expect(find.textContaining('dos decimales'), findsOneWidget);
    expect(m.data.prefs.rate, 0);
  });
  testWidgets('El planificador pide permiso antes de reemplazar una jornada', (
    t,
  ) async {
    final day = monday(DateTime.now());
    final shift = Shift(
      day: day,
      kind: Kind.normal,
      slot: const Slot(420, 900),
    );
    final m = await start(t, const Agenda().update([shift]));
    await tap(t, 'Planificar');
    await t.tap(find.text('Normal').first);
    await t.pumpAndSettle();
    await tap(t, 'Guardar semana · 8 h');
    expect(find.text('Reemplazar'), findsOneWidget);
    await tap(t, 'Volver');
    expect(m.data.shifts.single.id, shift.id);
  });
  testWidgets('Un mes cobrado requiere confirmación antes de revertir', (
    t,
  ) async {
    final d = date(DateTime.now());
    final s = Shift(
      day: d,
      kind: Kind.extra,
      slot: const Slot(420, 900),
      status: Status.done,
      rate: 501,
    );
    final m = await start(
      t,
      const Agenda().update([s]).pay(Payment(month(d), d, 300)),
    );
    await tap(t, 'Turnos');
    await tap(t, 'Revertir');
    await tap(t, 'Volver');
    expect(m.data.shifts.single.status, Status.done);
    await tap(t, 'Revertir');
    await tap(t, 'Confirmar');
    expect(m.data.period(d).balance, -300);
  });
}
