import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/change_signals.dart';
import '../../../core/time/clock.dart';
import '../domain/home_widget_gateway.dart';
import '../domain/home_widget_snapshot.dart';

/// Reads the widget's two workouts with one small query each, and watches two cheap signals.
class DriftHomeWidgetSource implements HomeWidgetSource {
  DriftHomeWidgetSource(this._db);

  final AppDatabase _db;

  /// The session table only: every write to a workout's exercises or sets also writes its session
  /// row (D14), so this covers ticking a set without watching the set tables. It emits on every
  /// such write, even when two land in the same millisecond; the service debounces and skips
  /// unchanged snapshots. The SQL text is unique to this watcher, because Drift shares streams by
  /// SQL text.
  @override
  Stream<Object?> watchActive() => _db
      .customSelect(
        '''
        SELECT COALESCE((SELECT id || ':' || updated_at FROM workout_sessions
                          WHERE status = 'active' AND deleted_at IS NULL LIMIT 1), '') AS home_widget_active
        ''',
        readsFrom: {_db.workoutSessions},
      )
      .watch();

  @override
  Stream<Object?> watchFinished() => watchFinishedWorkoutsVersion(_db);

  @override
  Future<HomeWidgetData> load() async =>
      HomeWidgetData(active: await _latest('active'), last: await _latest('finished'));

  /// The newest session with [status]: its done sets and category names, most-trained first (the
  /// same order as `DriftWorkoutRepository`'s session titles).
  Future<WidgetWorkout?> _latest(String status) async {
    final row = await _db.customSelect(
      '''
      SELECT s.title, s.started_at, s.ended_at, s.utc_offset_minutes,
        (SELECT COUNT(*) FROM workout_sets w JOIN session_exercises se ON se.id = w.session_exercise_id
           WHERE se.session_id = s.id AND w.completed_at IS NOT NULL) AS done_sets,
        (SELECT group_concat(name, char(31) ORDER BY n DESC, first_key) FROM (
           SELECT COALESCE(c.name, e.category_id) AS name, COUNT(w.id) AS n, MIN(se.sort_key) AS first_key
           FROM session_exercises se
           JOIN exercises e ON e.id = se.exercise_id
           LEFT JOIN categories c ON c.id = e.category_id
           LEFT JOIN workout_sets w ON w.session_exercise_id = se.id AND w.completed_at IS NOT NULL
           WHERE se.session_id = s.id
           GROUP BY e.category_id
        )) AS category_names
      FROM workout_sessions s
      WHERE s.status = ? AND s.deleted_at IS NULL
      ORDER BY s.started_at DESC
      LIMIT 1
      ''',
      variables: [Variable.withString(status)],
    ).getSingleOrNull();
    if (row == null) return null;
    final names = row.read<String?>('category_names');
    final endedAt = row.read<int?>('ended_at');
    return WidgetWorkout(
      title: row.read<String?>('title'),
      categoryNames: names == null || names.isEmpty ? const [] : names.split(String.fromCharCode(31)),
      startedAt: fromMs(row.read<int>('started_at')),
      endedAt: endedAt == null ? null : fromMs(endedAt),
      utcOffsetMinutes: row.read<int>('utc_offset_minutes'),
      completedSets: row.read<int>('done_sets'),
    );
  }
}
