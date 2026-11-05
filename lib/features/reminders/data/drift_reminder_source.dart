import 'dart:async';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/change_signals.dart';
import '../domain/reminders.dart';

class DriftReminderSource implements ReminderSource {
  DriftReminderSource(this._db);

  final AppDatabase _db;

  @override
  Future<Set<String>> trainedDays(DateTime today) async {
    final from = DateTime(today.year, today.month, today.day - 1).millisecondsSinceEpoch;
    final rows = await _db.customSelect(
      '''
      SELECT status, started_at, utc_offset_minutes FROM workout_sessions
       WHERE deleted_at IS NULL AND (status = 'active' OR started_at >= ?)
      ''',
      variables: [Variable.withInt(from)],
      readsFrom: {_db.workoutSessions},
    ).get();
    final days = <String>{};
    for (final r in rows) {
      // The day it was logged on, in the time zone it was logged in (ARCHITECTURE §6).
      final start = DateTime.fromMillisecondsSinceEpoch(r.read<int>('started_at'), isUtc: true)
          .add(Duration(minutes: r.read<int>('utc_offset_minutes')));
      days.add(localDayKey(start));
      // A workout still in progress counts for today too, even one started before midnight.
      if (r.read<String>('status') == 'active') days.add(localDayKey(today));
    }
    return days;
  }

  @override
  Future<Set<String>> checkedInDays(String fromDay) async {
    final rows = await _db.customSelect(
      'SELECT day FROM daily_checkins WHERE day >= ?',
      variables: [Variable.withString(fromDay)],
      readsFrom: {_db.dailyCheckins},
    ).get();
    return {for (final r in rows) r.read<String>('day')};
  }

  /// Three triggers. Finished workouts use the shared signal (D14). The workout in progress and
  /// check-ins have watch queries of their own: Drift shares stream queries by SQL text and
  /// variables, ignoring `readsFrom`, so their SQL is used by no other watcher.
  @override
  Stream<void> changes() {
    final active = _db
        .customSelect(
          "SELECT id AS reminder_active_id FROM workout_sessions WHERE status = 'active' AND deleted_at IS NULL",
          readsFrom: {_db.workoutSessions},
        )
        .watch()
        // Every set ticked bumps the session (D14); only starting or ending a workout matters here.
        .map((rows) => rows.isEmpty ? null : rows.first.read<String>('reminder_active_id'))
        .distinct();
    final checkins = _db
        .customSelect(
          'SELECT COUNT(*) || \':\' || COALESCE(SUM(updated_at), 0) AS reminder_checkins FROM daily_checkins',
          readsFrom: {_db.dailyCheckins},
        )
        .watch()
        .map((rows) => rows.single.read<String>('reminder_checkins'))
        .distinct();
    final sources = <Stream<Object?>>[watchFinishedWorkoutsVersion(_db), active, checkins];

    late final StreamController<void> controller;
    final subscriptions = <StreamSubscription<Object?>>[];
    controller = StreamController<void>(
      onListen: () {
        for (final s in sources) {
          subscriptions.add(s.listen((_) => controller.add(null), onError: controller.addError));
        }
      },
      onCancel: () async {
        for (final s in subscriptions) {
          await s.cancel();
        }
      },
    );
    return controller.stream;
  }
}
