import 'dart:async';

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
  // TableCalendar depends on the SDK Material localizations.
  // ignore: deprecated_member_use
  static const delegates = GlobalMaterialLocalizations.delegates;
  @override
  ConsumerState<Turnia> createState() => _TurniaState();
}

class _TurniaState extends ConsumerState<Turnia> {
  static const pages = [
    HomePage(),
    CalendarPage(),
    ShiftsPage(),
    IncomePage(),
    SettingsPage(),
  ];
  final messenger = GlobalKey<ScaffoldMessengerState>();
  late final router = GoRouter(
    routes: [
      StatefulShellRoute.indexedStack(
        branches: [
          for (var i = 0; i < pages.length; i++)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: FloatingBottomNavigation.items[i].$1,
                  builder: (_, _) => pages[i],
                ),
              ],
            ),
        ],
        builder: (context, state, nav) => AtmosphericBackground(
          child: Scaffold(
            body: nav,
            bottomNavigationBar: FloatingBottomNavigation(
              index: nav.currentIndex,
              onSelect: (i) => nav.goBranch(i),
            ),
          ),
        ),
      ),
    ],
  );
  late final AppLifecycleListener listener;
  Timer? automationTimer;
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
    automationTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => refresh(),
    );
    listener = AppLifecycleListener(
      onResume: () {
        ref.invalidate(nowProvider);
        refresh();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) refresh();
    });
  }

  @override
  void dispose() {
    automationTimer?.cancel();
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
      localizationsDelegates: Turnia.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: h24),
        child: child!,
      ),
    );
  }
}
