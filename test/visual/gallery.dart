// Entry point for the isolated Android visual review. Never imported by lib/.
import 'package:flutter/services.dart';
import 'package:turnia/app.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:turnia/data/database.dart';
import 'package:turnia/features/calendar/page.dart';
import 'package:turnia/features/home/page.dart';
import 'package:turnia/features/income/detail.dart';
import 'package:turnia/features/income/page.dart';
import 'package:turnia/features/notifications/reminders.dart';
import 'package:turnia/features/planner/page.dart';
import 'package:turnia/features/settings/page.dart';
import 'package:turnia/features/shifts/editor.dart';
import 'package:turnia/features/shifts/list.dart';
import 'package:turnia/ui/shared.dart';

final referenceDay = DateTime(2026, 12, 30);

class _Memory implements Store, Alerts {
  Agenda agenda;
  _Memory(this.agenda);
  @override
  Future<Agenda> load() async => agenda;
  @override
  Future<void> save(Agenda previous, Agenda next) async {
    agenda = next;
  }

  @override
  Future<bool> request() async => true;
  @override
  Future<void> sync(Agenda agenda) async {}
}

Agenda sample(int screen) {
  const p = Preferences(
    rate: 10000,
    normalAlert: true,
    extraAlert: true,
    confirmAlert: true,
  );
  final shifts = <Shift>[
    for (var m = 7; m < 12; m++)
      for (var i = 0; i < [5, 7, 4, 7, 8][m - 7]; i++)
        Shift(
          day: DateTime(2026, m, 1 + 3 * i),
          slot: p.extra,
          kind: Kind.extra,
          rate: p.rate,
          status: Status.done,
        ),
    for (final d in [3, 8, 12, 17, 22, 27])
      Shift(
        day: DateTime(2026, 12, d),
        slot: p.extra,
        kind: Kind.extra,
        rate: p.rate,
        status: Status.done,
      ),
    for (final d in [
      1,
      2,
      4,
      7,
      9,
      10,
      11,
      14,
      15,
      16,
      18,
      21,
      23,
      24,
      28,
      29,
      30,
      31,
    ])
      Shift(
        day: DateTime(2026, 12, d),
        slot: p.normal,
        kind: Kind.normal,
        status: d == 31 ? Status.pending : Status.done,
      ),
    if (screen != 5)
      Shift(
        day: referenceDay,
        slot: p.extra,
        kind: Kind.extra,
        rate: p.rate,
        note: 'Turno de reemplazo de una compañera.',
      ),
    if ([8, 9, 10, 12].contains(screen))
      Shift(
        day: DateTime(2026, 12, 31),
        slot: p.extra,
        kind: Kind.extra,
        rate: p.rate,
      ),
    if ([1, 2, 3, 4, 6].contains(screen))
      Shift(
        day: DateTime(2027, 1, 2),
        slot: p.extra,
        kind: Kind.extra,
        rate: p.rate,
      ),
  ];
  var a = const Agenda(prefs: p).update(shifts);
  for (var m = 7; m <= 10; m++) {
    final d = DateTime(2026, m);
    a = a.pay(Payment(d, month(d, 2), a.period(d).generated));
  }
  return a;
}

Widget galleryPage(int number, {double scale = 1}) {
  final day = referenceDay;
  final a = sample(number);
  final memory = _Memory(a);
  final page = switch (number) {
    1 => const HomePage(),
    2 => const CalendarPage(),
    3 => const CalendarPage(initialWeekly: true),
    4 => DayPage(day),
    5 => Editor(day, initial: Kind.extra),
    6 => Planner(day, plan: WeekPlan.copy(day, a.shifts)),
    7 => MovePage(a.onDay(day).firstWhere((v) => v.extra)),
    8 => const ShiftsPage(initialFilter: Status.done),
    9 => const IncomePage(),
    10 => PeriodDetails(month(day)),
    11 => const SettingsPage(),
    _ => const IncomePage(initialCount: true),
  };
  final index = switch (number) {
    1 => 0,
    2 || 3 => 1,
    8 => 2,
    9 || 12 => 3,
    11 => 4,
    _ => -1,
  };
  return ProviderScope(
    key: ValueKey(number),
    overrides: [
      controllerProvider.overrideWith(() => Controller(memory, a, memory)),
      nowProvider.overrideWithValue(DateTime(2026, 12, 30, 10)),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('es', 'PA'),
      supportedLocales: const [Locale('es', 'PA')],
      localizationsDelegates: Turnia.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          alwaysUse24HourFormat: true,
          textScaler: TextScaler.linear(scale),
        ),
        child: child!,
      ),
      home: index < 0
          ? page
          : AtmosphericBackground(
              child: Scaffold(
                body: page,
                bottomNavigationBar: FloatingBottomNavigation(
                  index: index,
                  onSelect: (_) {},
                ),
              ),
            ),
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  final screen = ValueNotifier(1);
  HardwareKeyboard.instance.addHandler((event) {
    if (event is! KeyDownEvent) return false;
    final key = '1234567890AB'.indexOf(event.logicalKey.keyLabel.toUpperCase());
    if (key < 0) return false;
    screen.value = key + 1;
    return true;
  });
  runApp(
    ValueListenableBuilder(
      valueListenable: screen,
      builder: (_, value, _) => galleryPage(value),
    ),
  );
}
