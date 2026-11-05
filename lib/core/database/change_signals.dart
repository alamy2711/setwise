import 'app_database.dart';

/// A value that changes whenever finished or trashed workouts change, and not while the workout
/// in progress is edited.
///
/// It reads only `workout_sessions` (about 1,500 rows after five years), so it is cheap to run on
/// every write. That works because every change to a workout's exercises or sets also bumps the
/// session's `updated_at` (`DriftWorkoutRepository`, tested). Integer sums stay exact, where a
/// float total of epoch milliseconds would not after a few thousand workouts. Exercise renames are included so
/// lists that show current names refresh too. History, trash and all analytics recompute from
/// this signal instead of on every table write.
Stream<String> watchFinishedWorkoutsVersion(AppDatabase db) => db
    .customSelect(
      '''
      SELECT
        (SELECT COUNT(*) || ':' || COALESCE(SUM(updated_at), 0) || ':' || COALESCE(SUM(started_at), 0) || ':' ||
                COALESCE(SUM(ended_at), 0) || ':' || COALESCE(SUM(deleted_at), 0)
           FROM workout_sessions WHERE status = 'finished') || '|' ||
        (SELECT COALESCE(SUM(updated_at), 0) FROM exercises) AS v
      ''',
      readsFrom: {db.workoutSessions, db.sessionExercises, db.workoutSets, db.exercises},
    )
    .watch()
    .map((rows) => rows.single.read<String>('v'))
    .distinct();
