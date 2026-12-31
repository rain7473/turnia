import 'package:go_router/go_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'features/home/page.dart';
import 'features/calendar/page.dart';
import 'features/shifts/list.dart';
import 'features/income/page.dart';
import 'features/settings/page.dart';
import 'ui/shared.dart';

class Turnia extends ConsumerStatefulWidget {
  const Turnia({super.key});
  @override
  ConsumerState<Turnia> createState() => _TurniaState();
}

class _TurniaState extends ConsumerState<Turnia> {
  static const pages = [
    ('/', 'Inicio', Icons.home_outlined, Icons.home_rounded, HomePage()),
    (
      '/calendario',
      'Calendario',
      Icons.calendar_month_outlined,
      Icons.calendar_month,
      CalendarPage(),
    ),
    (
      '/turnos',
      'Turnos',
      Icons.event_note_outlined,
      Icons.event_note,
      ShiftsPage(),
    ),
    (
      '/ingresos',
      'Ingresos',
      Icons.bar_chart_outlined,
      Icons.bar_chart_rounded,
      IncomePage(),
    ),
    (
      '/ajustes',
      'Ajustes',
      Icons.settings_outlined,
      Icons.settings,
      SettingsPage(),
    ),
  ];
  final messenger = GlobalKey<ScaffoldMessengerState>();
  late final router = GoRouter(
    routes: [
      StatefulShellRoute.indexedStack(
        branches: [
          for (final page in pages)
            StatefulShellBranch(
              routes: [GoRoute(path: page.$1, builder: (_, _) => page.$5)],
            ),
        ],
        builder: (context, state, nav) => Scaffold(
          body: nav,
          bottomNavigationBar: NavigationBar(
            selectedIndex: nav.currentIndex,
            onDestinationSelected: (i) => nav.goBranch(i),
            destinations: [
              for (final page in pages)
                NavigationDestination(
                  icon: Icon(page.$3),
                  selectedIcon: Icon(page.$4, color: teal),
                  label: page.$2,
                ),
            ],
          ),
        ),
      ),
    ],
  );
  late final AppLifecycleListener listener;
  Future<void> refresh() async {
    try {
      await ref.read(controllerProvider.notifier).refresh();
    } catch (_) {
      if (mounted) {
        messenger.currentState?.showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudieron sincronizar los recordatorios. Revisa Ajustes.',
            ),
          ),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    listener = AppLifecycleListener(
      onResume: () {
        setState(() {});
        refresh();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) refresh();
    });
  }

  @override
  void dispose() {
    router.dispose();
    listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h24 = ref.watch(controllerProvider.select((a) => a.prefs.h24));
    return MaterialApp.router(
      title: 'Turnia',
      debugShowCheckedModeBanner: false,
      theme: turniaTheme,
      routerConfig: router,
      scaffoldMessengerKey: messenger,
      locale: const Locale('es', 'PA'),
      supportedLocales: const [Locale('es', 'PA')],
      // TableCalendar depends on the framework's Material localizations.
      // ignore: deprecated_member_use
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: h24),
        child: child!,
      ),
    );
  }
}
