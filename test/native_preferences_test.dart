import 'package:flutter_test/flutter_test.dart';
import 'package:turnia/core/agenda.dart';
import 'package:turnia/features/notifications/reminders.dart';

void main() {
  test('Tema y anticipaciones se conservan al serializar', () {
    final p = Preferences.read({
      ...const Preferences().toJson(),
      'appearance': 'dark',
      'extraLeads': [1440, 720, 120, 60, 30, 15],
      'normalLeads': [],
    });
    final restored = Agenda.read(
      Agenda(prefs: p)
          .toJson()
          .map((k, v) => MapEntry(k, k == 'prefs' ? p.toJson() : v)),
    );
    expect(restored.prefs.appearance, 'dark');
    expect(restored.prefs.extraLeads.length, 6);
  });
  test('Varios avisos, sin duplicados, se recalculan al mover y cancelar', () {
    final now = DateTime(2026, 1, 1);
    final s = Shift(
      day: DateTime(2026, 1, 3),
      kind: Kind.extra,
      slot: const Slot(420, 900),
    );
    final a = Agenda(
      prefs: const Preferences(
        extraAlert: true,
        extraLeadsOverride: [1440, 60, 60],
      ),
    ).update([s]);
    final before = reminders(a, now);
    expect(before.length, 2);
    final moved = reminders(a.update([s.edit(day: DateTime(2026, 1, 4))]), now);
    expect(
      before
          .map((r) => r.key)
          .toSet()
          .intersection(moved.map((r) => r.key).toSet()),
      isEmpty,
    );
    expect(
      reminders(a.update([s.edit(status: Status.cancelled)]), now),
      isEmpty,
    );
  });
}
