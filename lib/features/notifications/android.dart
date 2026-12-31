import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/agenda.dart';
import 'reminders.dart';
import 'widget.dart';
import '../../ui/material.dart';

final notificationDay = ValueNotifier<String?>(null);

class AndroidAlerts implements Alerts {
  final plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await plugin.initialize(
      onDidReceiveNotificationResponse: (r) {
        notificationDay.value = _day(r.payload);
      },
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_reminder'),
      ),
    );
    final launch = await plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      notificationDay.value = _day(launch?.notificationResponse?.payload);
    }
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin get android => plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()!;
  String? _day(String? payload) =>
      RegExp(r'\d{4}-\d{2}-\d{2}').firstMatch(payload ?? '')?.group(0);
  @override
  Future<bool> request() async {
    await _init();
    return await android.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> sync(Agenda agenda) async {
    await _init();
    await updateTurniaWidget(agenda);
    if (!agenda.prefs.notifications) {
      await plugin.cancelAllPendingNotifications();
      return;
    }
    if (await android.areNotificationsEnabled() != true) {
      await plugin.cancelAllPendingNotifications();
      throw const Rule('Activa el permiso de notificaciones en Android.');
    }
    final zone = await FlutterTimezone.getLocalTimezone();
    // DateTime already represents the local instant. If Android reports a
    // custom fixed offset, convert that same instant to UTC for AlarmManager.
    final location = tz.timeZoneDatabase.locations[zone.identifier] ?? tz.UTC;
    tz.setLocalLocation(location);
    final wanted = {
      for (final r in reminders(agenda, DateTime.now()).take(450))
        '${zone.identifier}/${r.key}': r,
    };
    final queued = await plugin.pendingNotificationRequests();
    final used = <int>{};
    for (final old in queued) {
      if (old.id == 2147483646) continue;
      if (wanted.remove(old.payload) == null) {
        await plugin.cancel(id: old.id);
      } else {
        used.add(old.id);
      }
    }
    var id = 1;
    for (final entry in wanted.entries) {
      while (used.contains(id)) {
        id++;
      }
      final r = entry.value;
      var stable = 2166136261;
      for (final c in entry.key.codeUnits) {
        stable = ((stable ^ c) * 16777619) & 0x7fffffff;
      }
      id = stable == 2147483646 ? stable - 1 : stable;
      while (used.contains(id)) {
        id++;
      }
      used.add(id);
      await plugin.zonedSchedule(
        id: id++,
        title: r.title,
        body: r.body,
        payload: entry.key,
        scheduledDate: tz.TZDateTime.from(r.at, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'agenda',
            'Agenda y cobros',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
