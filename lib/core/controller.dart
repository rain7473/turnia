import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../features/notifications/reminders.dart';
import 'agenda.dart';
export 'agenda.dart';

final controllerProvider = NotifierProvider<Controller, Agenda>(
  () => throw StateError('Inicializa Turnia'),
);

class Controller extends Notifier<Agenda> {
  Controller(this.store, this.initial, this.alerts);
  final Agenda initial;
  final Store store;
  final Alerts alerts;
  bool _saving = false;
  @override
  Agenda build() => initial;
  Future<void> _queue = Future.value();
  Future<void> refresh() {
    final task = _queue.then((_) async {
      if (!_saving) {
        if (store is TurniaDb) state = await store.load();
        final from = state, next = state.reconcile(DateTime.now());
        if (!identical(from, next)) {
          _saving = true;
          try {
            await store.save(from, next);
            state = next;
          } finally {
            _saving = false;
          }
        }
      }
      await alerts.sync(state);
    });
    _queue = task.catchError((Object _) {});
    return task;
  }

  Future<void> commit(Agenda from, Agenda next) async {
    check(
      !_saving && identical(state, from),
      'La agenda cambió. Vuelve a intentarlo.',
    );
    next.prefs.validate();
    next.automation.validate();
    _saving = true;
    try {
      await store.save(from, next);
      state = next;
    } finally {
      _saving = false;
    }
    try {
      await refresh();
    } catch (_) {
      throw const AlertFailure();
    }
  }
}

class AlertFailure implements Exception {
  const AlertFailure();
}
