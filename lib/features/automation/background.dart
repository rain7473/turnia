import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/database.dart';

const automationChannel = MethodChannel('turnia/automation');
Future<void> scheduleAutomation() async {
  if (!Platform.isAndroid) return;
  await automationChannel.invokeMethod<void>('schedule');
}

@pragma('vm:entry-point')
Future<void> automationBackground() async {
  WidgetsFlutterBinding.ensureInitialized();
  TurniaDb? db;
  try {
    final directory = await getApplicationSupportDirectory();
    db = TurniaDb.file(File('${directory.path}/turnia.sqlite'));
    await db.transaction(() async {
      final previous = await db!.load();
      final next = previous.reconcile(DateTime.now());
      if (!identical(previous, next)) await db!.save(previous, next);
    });
  } finally {
    await db?.close();
    await automationChannel.invokeMethod<void>('finished');
  }
}
