import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/change_signals.dart';
import '../domain/glance.dart';

/// The queries behind Train's and History's pictures. Read-only, and each SQL text is its own, so
/// Drift never shares one of these streams with a different query.
class DriftGlanceRepository implements GlanceRepository {
  DriftGlanceRepository(this._db);

  final AppDatabase _db;

  /// Rows of (owner, exercise, category, sets, muscle, role) → exercises per owner, in row order.
  static Map<String, List<WorkedExercise>> _group(List<QueryRow> rows) {
    final out = <String, Map<String, WorkedExercise>>{};
    for (final r in rows) {
      final owner = r.read<String>('owner');
      final ex = r.read<String>('ex');
      final byEx = out.putIfAbsent(owner, () => {});
      final e = byEx[ex] ??= WorkedExercise(
        exerciseId: ex,
        categoryId: r.read<String>('cat'),
        sets: r.read<int>('sets'),
        primary: <String>{},
        secondary: <String>{},
      );
      final muscle = r.read<String?>('muscle');
      if (muscle == null) continue;
      (r.read<String?>('role') == 'primary' ? e.primary : e.secondary).add(muscle);
    }
    return {for (final MapEntry(:key, :value) in out.entries) key: value.values.toList()};
  }

  @override
  Future<List<WorkedExercise>> sessionExercises(String sessionId) async {
    final rows = await _db.customSelect(
      '''
      WITH glance_done AS (
        SELECT se.session_id AS owner, se.exercise_id AS ex, MIN(se.sort_key) AS first_key, COUNT(w.id) AS sets
        FROM session_exercises se
        JOIN workout_sets w ON w.session_exercise_id = se.id
          AND w.completed_at IS NOT NULL AND w.set_type != 'warmup'
        WHERE se.session_id = ?
        GROUP BY se.exercise_id
      )
      SELECT d.owner, d.ex, d.sets, e.category_id AS cat, em.muscle_id AS muscle, em.role AS role
      FROM glance_done d
      JOIN exercises e ON e.id = d.ex
      LEFT JOIN exercise_muscles em ON em.exercise_id = d.ex
      ORDER BY d.first_key
      ''',
      variables: [Variable.withString(sessionId)],
    ).get();
    return _group(rows)[sessionId] ?? const [];
  }

  @override
  Stream<Map<String, List<WorkedExercise>>> watchTemplateExercises() => _db.customSelect(
        '''
        WITH glance_planned AS (
          SELECT te.template_id AS owner, te.exercise_id AS ex, MIN(te.sort_key) AS first_key, COUNT(ts.id) AS sets
          FROM template_exercises te
          LEFT JOIN template_sets ts ON ts.template_exercise_id = te.id
          GROUP BY te.template_id, te.exercise_id
        )
        SELECT p.owner, p.ex, p.sets, e.category_id AS cat, em.muscle_id AS muscle, em.role AS role
        FROM glance_planned p
        JOIN exercises e ON e.id = p.ex
        LEFT JOIN exercise_muscles em ON em.exercise_id = p.ex
        ORDER BY p.owner, p.first_key
        ''',
        readsFrom: {_db.templateExercises, _db.templateSets, _db.exercises, _db.exerciseMuscles},
      ).watch().map(_group);

  @override
  Stream<String> watchFinishedVersion() => watchFinishedWorkoutsVersion(_db);
}
