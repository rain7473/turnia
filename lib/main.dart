import 'dart:io';

import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'features/automation/background.dart';
export 'features/automation/background.dart' show automationBackground;
import 'features/automation/page.dart';
import 'data/database.dart';
import 'features/notifications/android.dart';
import 'features/google_calendar/service.dart';
import 'ui/shared.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TurniaStartup(load: _openAgenda));
}

Future<Widget> _openAgenda() async {
  await initializeDateFormatting('es');
  final folder = await getApplicationSupportDirectory();
  final db = TurniaDb.file(File('${folder.path}/turnia.sqlite'));
  try {
    final initial = await db.load();
    try {
      await scheduleAutomation();
    } on Exception {
      /* Resume reconciliation remains available. */
    }
    return ProviderScope(
      overrides: [
        controllerProvider.overrideWith(
          () => Controller(
            db,
            initial,
            AndroidAlerts(),
            syncCalendar: () => GoogleCalendarSync(db).drain(),
          ),
        ),
      ],
      child: const _ConfiguredApp(),
    );
  } catch (_) {
    await db.close();
    rethrow;
  }
}

// Keep the failed connection separate from the live agenda. Retrying never
// writes an empty state over a database that could not be opened.
class TurniaStartup extends StatefulWidget {
  const TurniaStartup({super.key, required this.load});
  final Future<Widget> Function() load;
  @override
  State<TurniaStartup> createState() => _TurniaStartupState();
}

class _TurniaStartupState extends State<TurniaStartup> {
  late Future<Widget> pending = widget.load();
  @override
  Widget build(BuildContext context) => FutureBuilder<Widget>(
    future: pending,
    builder: (context, result) {
      if (result.hasData) return result.requireData;
      final failed =
          result.connectionState == ConnectionState.done && result.hasError;
      return MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        builder: (context, child) {
          AppColors.dark = Theme.of(context).brightness == Brightness.dark;
          return child!;
        },
        debugShowCheckedModeBanner: false,
        locale: const Locale('es', 'PA'),
        supportedLocales: const [Locale('es', 'PA')],
        localizationsDelegates: Turnia.delegates,
        home: AtmosphericBackground(
          child: Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: inset,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: GlassPanel(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Turnia', style: AppTypography.title),
                          gap,
                          if (failed) ...[
                            const Text(
                              'No se pudo abrir la agenda. Vuelve a intentarlo para acceder a tus datos.',
                              textAlign: TextAlign.center,
                            ),
                            gap,
                            PrimaryButton(
                              'Reintentar',
                              () => setState(() {
                                pending = widget.load();
                              }),
                            ),
                          ] else ...[
                            const CircularProgressIndicator.adaptive(),
                            gap,
                            Text(
                              'Abriendo la agenda…',
                              style: AppTypography.subtitle,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _ConfiguredApp extends ConsumerWidget {
  const _ConfiguredApp();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(controllerProvider);
    final existing =
        a.shifts.isNotEmpty || a.payments.isNotEmpty || a.plans.isNotEmpty;
    if (a.automation.completed || existing) return const Turnia();
    return MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: a.prefs.appearance == 'dark'
          ? ThemeMode.dark
          : a.prefs.appearance == 'light'
          ? ThemeMode.light
          : ThemeMode.system,
      builder: (context, child) {
        AppColors.dark = Theme.of(context).brightness == Brightness.dark;
        return child!;
      },
      debugShowCheckedModeBanner: false,
      locale: const Locale('es', 'PA'),
      supportedLocales: const [Locale('es', 'PA')],
      localizationsDelegates: Turnia.delegates,
      home: const SetupPage(first: true),
    );
  }
}
