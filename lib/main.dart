import 'dart:io';

import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'data/database.dart';
import 'features/notifications/android.dart';
import 'ui/shared.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  final folder = await getApplicationSupportDirectory();
  final db = TurniaDb.file(File('${folder.path}/turnia.sqlite'));
  final initial = await db.load();
  runApp(
    ProviderScope(
      overrides: [
        controllerProvider.overrideWith(
          () => Controller(db, initial, AndroidAlerts()),
        ),
      ],
      child: const Turnia(),
    ),
  );
}
