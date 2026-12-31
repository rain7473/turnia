import 'package:home_widget/home_widget.dart';

import '../../ui/shared.dart';

Future<void> updateTurniaWidget(Agenda a) async {
  final now = DateTime.now();
  final all =
      a
          .between(date(now), plus(now, 90))
          .where(
            (s) =>
                s.active &&
                s.kind.work &&
                s.status == Status.pending &&
                s.end.isAfter(now),
          )
          .toList()
        ..sort((a, b) => a.start.compareTo(b.start));
  final s = all.where((s) => s.extra).firstOrNull ?? all.firstOrNull;
  await HomeWidget.saveWidgetData<String>(
    'title',
    s?.kind.title ?? 'Sin próximas jornadas',
  );
  await HomeWidget.saveWidgetData<String>(
    'detail',
    s == null
        ? 'Abre Turnia para planificar'
        : '${fmt(s.day)}\n${range(s.slot, a.prefs.h24)}',
  );
  await HomeWidget.saveWidgetData<String>(
    'day',
    s == null ? '' : keyDate(s.day),
  );
  await HomeWidget.saveWidgetData<int>(
    'start',
    s?.start.millisecondsSinceEpoch ?? 0,
  );
  await HomeWidget.updateWidget(androidName: 'TurniaWidget');
}
