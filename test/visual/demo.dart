// Interactive demo, isolated from the production database.
import 'package:intl/date_symbol_data_local.dart';
import 'package:turnia/app.dart';
import 'package:turnia/data/database.dart';
import 'package:turnia/features/notifications/reminders.dart';
import 'package:turnia/ui/shared.dart';

import 'gallery.dart' show sample;

class DemoMemory implements Store, Alerts {
  Agenda agenda;
  DemoMemory(this.agenda);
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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  final agenda = sample(9).update([
    Shift(
      day: DateTime(2027, 1, 2),
      slot: const Slot(900, 1380),
      kind: Kind.extra,
      rate: 10000,
    ),
  ]);
  final memory = DemoMemory(agenda);
  runApp(
    ProviderScope(
      overrides: [
        controllerProvider.overrideWith(
          () => Controller(memory, agenda, memory),
        ),
        nowProvider.overrideWithValue(DateTime(2026, 12, 30, 10)),
      ],
      child: const Turnia(),
    ),
  );
}
