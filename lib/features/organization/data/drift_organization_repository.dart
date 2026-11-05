import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/sort_key.dart';
import '../domain/organization.dart';

class DriftOrganizationRepository implements OrganizationRepository {
  DriftOrganizationRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  @override
  Stream<Set<String>> watchFavoriteIds() =>
      _db.select(_db.exerciseFavorites).watch().map((rows) => {for (final r in rows) r.exerciseId});

  @override
  Stream<List<String>> watchPinnedIds() =>
      (_db.select(_db.exercisePins)..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
          .watch()
          .map((rows) => [for (final r in rows) r.exerciseId]);

  @override
  Future<void> setFavorite(String exerciseId, {required bool favorite}) async {
    if (favorite) {
      await _db.into(_db.exerciseFavorites).insert(
            ExerciseFavoritesCompanion.insert(exerciseId: exerciseId, createdAt: _clock.now().ms),
            mode: InsertMode.insertOrIgnore,
          );
    } else {
      await (_db.delete(_db.exerciseFavorites)..where((t) => t.exerciseId.equals(exerciseId))).go();
    }
  }

  @override
  Future<void> setPinned(String exerciseId, {required bool pinned}) async {
    if (!pinned) {
      await (_db.delete(_db.exercisePins)..where((t) => t.exerciseId.equals(exerciseId))).go();
      return;
    }
    await _db.transaction(() async {
      final last = await (_db.select(_db.exercisePins)
            ..orderBy([(t) => OrderingTerm(expression: t.sortKey, mode: OrderingMode.desc)])
            ..limit(1))
          .getSingleOrNull();
      await _db.into(_db.exercisePins).insert(
            ExercisePinsCompanion.insert(exerciseId: exerciseId, sortKey: SortKey.after(last?.sortKey)),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  @override
  Future<void> movePin(String exerciseId, int newIndex) async {
    await _db.transaction(() async {
      final rows = await (_db.select(_db.exercisePins)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).get();
      final others = rows.where((r) => r.exerciseId != exerciseId).toList();
      final i = newIndex.clamp(0, others.length);
      final key = SortKey.between(i == 0 ? null : others[i - 1].sortKey, i == others.length ? null : others[i].sortKey);
      await (_db.update(_db.exercisePins)..where((t) => t.exerciseId.equals(exerciseId)))
          .write(ExercisePinsCompanion(sortKey: Value(key)));
    });
  }

  @override
  Stream<List<ExerciseUsage>> watchUsage({Duration window = const Duration(days: 90)}) {
    final since = _clock.now().subtract(window).ms;
    return _db
        .customSelect(
          '''
          SELECT se.exercise_id AS exercise_id, MAX(s.started_at) AS last_used, COUNT(DISTINCT s.id) AS sessions
          FROM session_exercises se
          JOIN workout_sessions s ON s.id = se.session_id
          WHERE s.deleted_at IS NULL AND s.status = 'finished' AND s.started_at >= ?
          GROUP BY se.exercise_id
          ORDER BY last_used DESC
          ''',
          variables: [Variable.withInt(since)],
          readsFrom: {_db.sessionExercises, _db.workoutSessions},
        )
        .watch()
        .map((rows) => [
              for (final r in rows)
                ExerciseUsage(
                  exerciseId: r.read<String>('exercise_id'),
                  lastUsedAt: fromMs(r.read<int>('last_used')),
                  sessionCount: r.read<int>('sessions'),
                ),
            ]);
  }
}
