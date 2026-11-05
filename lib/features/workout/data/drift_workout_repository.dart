import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/change_signals.dart';
import '../../../core/time/clock.dart';
import '../../../core/units/load.dart';
import '../../../core/utils/ids.dart';
import '../../../core/utils/sort_key.dart';
import '../../exercises/domain/tracking_type.dart';
import '../domain/workout.dart';
import '../domain/workout_repository.dart';

WorkoutSet setFromRow(WorkoutSetRow r) => WorkoutSet(
      id: r.id,
      sessionExerciseId: r.sessionExerciseId,
      sortKey: r.sortKey,
      setType: SetType.fromDb(r.setType),
      load: r.loadValue == null || r.loadUnit == null ? null : Load(r.loadValue!, LoadUnit.fromDb(r.loadUnit!)),
      reps: r.reps,
      duration: r.durationMs == null ? null : Duration(milliseconds: r.durationMs!),
      distanceM: r.distanceM,
      rpe: r.rpe,
      rir: r.rir,
      completedAt: r.completedAt == null ? null : fromMs(r.completedAt!),
      notes: r.notes,
    );

SessionExercise sessionExerciseFromRow(SessionExerciseRow r, List<WorkoutSet> sets) => SessionExercise(
      id: r.id,
      sessionId: r.sessionId,
      exerciseId: r.exerciseId,
      equipmentId: r.equipmentId,
      sortKey: r.sortKey,
      exerciseName: r.exerciseNameSnapshot,
      equipmentName: r.equipmentNameSnapshot,
      trackingType: TrackingType.fromDb(r.trackingTypeSnapshot),
      sets: sets,
      supersetKey: r.supersetKey,
      restSeconds: r.restSeconds,
      notes: r.notes,
    );

class DriftWorkoutRepository implements WorkoutRepository {
  DriftWorkoutRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  int get _now => _clock.now().ms;

  // ---------------------------------------------------------------------------------------------
  // Reading sessions

  Future<WorkoutSession?> _load(WorkoutSessionRow? s) async {
    if (s == null) return null;
    final exercises = await (_db.select(_db.sessionExercises)
          ..where((t) => t.sessionId.equals(s.id))
          ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
        .get();
    final sets = exercises.isEmpty
        ? <WorkoutSetRow>[]
        : await (_db.select(_db.workoutSets)
              ..where((t) => t.sessionExerciseId.isIn(exercises.map((e) => e.id)))
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
            .get();
    final bySe = <String, List<WorkoutSet>>{};
    for (final r in sets) {
      bySe.putIfAbsent(r.sessionExerciseId, () => []).add(setFromRow(r));
    }
    return WorkoutSession(
      id: s.id,
      title: s.title,
      status: s.status == 'active' ? SessionStatus.active : SessionStatus.finished,
      startedAt: fromMs(s.startedAt),
      endedAt: s.endedAt == null ? null : fromMs(s.endedAt!),
      utcOffsetMinutes: s.utcOffsetMinutes,
      gymId: s.gymId,
      notes: s.notes,
      restTimerEndsAt: s.restTimerEndsAt == null ? null : fromMs(s.restTimerEndsAt!),
      restTimerTotal: s.restTimerTotalMs == null ? null : Duration(milliseconds: s.restTimerTotalMs!),
      deletedAt: s.deletedAt == null ? null : fromMs(s.deletedAt!),
      exercises: [for (final e in exercises) sessionExerciseFromRow(e, bySe[e.id] ?? const [])],
    );
  }

  /// Re-reads on any change to the three workout tables. A session is small, and this keeps every
  /// derived view consistent with what is on disk (D7).
  ///
  /// Drift shares one stream per SQL text and variables, whatever `readsFrom` says, so every
  /// table-trigger watcher in the app needs its own SQL text.
  Stream<T> _watchWorkoutTables<T>(Future<T> Function() read) => _db
      .customSelect('SELECT 1 AS workout_tables', readsFrom: {_db.workoutSessions, _db.sessionExercises, _db.workoutSets})
      .watch()
      .asyncMap((_) => read());

  Future<WorkoutSessionRow?> _activeRow() => (_db.select(_db.workoutSessions)
        ..where((t) => t.status.equals('active') & t.deletedAt.isNull())
        ..limit(1))
      .getSingleOrNull();

  @override
  Future<WorkoutSession?> getActive() async => _load(await _activeRow());

  @override
  Stream<WorkoutSession?> watchActive() => _watchWorkoutTables(getActive);

  @override
  Future<WorkoutSession?> getSession(String id) async =>
      _load(await (_db.select(_db.workoutSessions)..where((t) => t.id.equals(id))).getSingleOrNull());

  @override
  Stream<WorkoutSession?> watchSession(String id) => _watchWorkoutTables(() => getSession(id));

  // ---------------------------------------------------------------------------------------------
  // Session lifecycle

  @override
  Future<String> startSession({String? title, String? gymId}) => _db.transaction(() async {
        final active = await _activeRow();
        if (active != null) throw ActiveSessionExists(active.id);
        final id = newId();
        final now = _clock.now();
        await _db.into(_db.workoutSessions).insert(WorkoutSessionsCompanion.insert(
              id: id,
              title: Value(title),
              status: 'active',
              startedAt: now.ms,
              utcOffsetMinutes: now.timeZoneOffset.inMinutes,
              gymId: Value(gymId),
              createdAt: now.ms,
              updatedAt: now.ms,
            ));
        return id;
      });

  Future<void> _removeEmptyRows(String sessionId) async {
    await _db.customStatement(
      '''
      DELETE FROM workout_sets
      WHERE completed_at IS NULL AND load_value IS NULL AND reps IS NULL
        AND duration_ms IS NULL AND distance_m IS NULL
        AND session_exercise_id IN (SELECT id FROM session_exercises WHERE session_id = ?)
      ''',
      [sessionId],
    );
    await _db.customStatement(
      '''
      DELETE FROM session_exercises
      WHERE session_id = ? AND NOT EXISTS (SELECT 1 FROM workout_sets w WHERE w.session_exercise_id = session_exercises.id)
      ''',
      [sessionId],
    );
  }

  @override
  Future<void> finishSession(String id) => _db.transaction(() async {
        await _removeEmptyRows(id);
        final now = _now;
        await (_db.update(_db.workoutSessions)..where((t) => t.id.equals(id))).write(WorkoutSessionsCompanion(
          status: const Value('finished'),
          endedAt: Value(now),
          restTimerEndsAt: const Value(null),
          restTimerTotalMs: const Value(null),
          updatedAt: Value(now),
        ));
      });

  Future<int> _completedCount(String sessionId) async {
    final row = await _db.customSelect(
      '''
      SELECT COUNT(*) AS n FROM workout_sets w
      JOIN session_exercises se ON se.id = w.session_exercise_id
      WHERE se.session_id = ? AND w.completed_at IS NOT NULL
      ''',
      variables: [Variable.withString(sessionId)],
    ).getSingle();
    return row.read<int>('n');
  }

  @override
  Future<void> discardActive(String id) => _db.transaction(() async {
        if (await _completedCount(id) == 0) {
          await (_db.delete(_db.workoutSessions)..where((t) => t.id.equals(id))).go();
        } else {
          await _trash(id);
        }
      });

  @override
  Future<void> updateSessionInfo(String id, {String? title, String? notes, DateTime? startedAt, DateTime? endedAt}) {
    String? clean(String? s) => s == null || s.trim().isEmpty ? null : s.trim();
    return (_db.update(_db.workoutSessions)..where((t) => t.id.equals(id))).write(WorkoutSessionsCompanion(
      title: title == null ? const Value.absent() : Value(clean(title)),
      notes: notes == null ? const Value.absent() : Value(clean(notes)),
      startedAt: startedAt == null ? const Value.absent() : Value(startedAt.ms),
      endedAt: endedAt == null ? const Value.absent() : Value(endedAt.ms),
      updatedAt: Value(_now),
    ));
  }

  @override
  Future<void> setRestTimer(String sessionId, {required DateTime endsAt, required Duration total}) =>
      (_db.update(_db.workoutSessions)..where((t) => t.id.equals(sessionId))).write(WorkoutSessionsCompanion(
        restTimerEndsAt: Value(endsAt.ms),
        restTimerTotalMs: Value(total.inMilliseconds),
      ));

  @override
  Future<void> clearRestTimer(String sessionId) =>
      (_db.update(_db.workoutSessions)..where((t) => t.id.equals(sessionId))).write(const WorkoutSessionsCompanion(
        restTimerEndsAt: Value(null),
        restTimerTotalMs: Value(null),
      ));

  Future<void> _touchSession(String sessionId) => (_db.update(_db.workoutSessions)
        ..where((t) => t.id.equals(sessionId)))
      .write(WorkoutSessionsCompanion(updatedAt: Value(_now)));

  /// Every change to a workout's exercises or sets bumps the session's `updated_at`: the cheap
  /// change signal for history and analytics depends on it (`watchFinishedWorkoutsVersion`).
  Future<void> _touchByEntry(String sessionExerciseId) => _db.customUpdate(
        'UPDATE workout_sessions SET updated_at = ? '
        'WHERE id = (SELECT session_id FROM session_exercises WHERE id = ?)',
        variables: [Variable.withInt(_now), Variable.withString(sessionExerciseId)],
        updates: {_db.workoutSessions},
      );

  Future<void> _touchBySet(String setId) => _db.customUpdate(
        'UPDATE workout_sessions SET updated_at = ? WHERE id = '
        '(SELECT se.session_id FROM session_exercises se JOIN workout_sets w ON w.session_exercise_id = se.id WHERE w.id = ?)',
        variables: [Variable.withInt(_now), Variable.withString(setId)],
        updates: {_db.workoutSessions},
      );

  // ---------------------------------------------------------------------------------------------
  // Exercises in a session

  Future<SessionExerciseRow> _seRow(String id) =>
      (_db.select(_db.sessionExercises)..where((t) => t.id.equals(id))).getSingle();

  Future<List<SessionExerciseRow>> _seRows(String sessionId) => (_db.select(_db.sessionExercises)
        ..where((t) => t.sessionId.equals(sessionId))
        ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
      .get();

  Future<String?> _equipmentName(String? equipmentId) async {
    if (equipmentId == null) return null;
    final row = await (_db.select(_db.equipment)..where((t) => t.id.equals(equipmentId))).getSingleOrNull();
    return row?.name;
  }

  @override
  Future<String> addExercise(String sessionId, String exerciseId, {String? equipmentId}) =>
      _db.transaction(() async {
        final exercise = await (_db.select(_db.exercises)..where((t) => t.id.equals(exerciseId))).getSingle();
        final session = await (_db.select(_db.workoutSessions)..where((t) => t.id.equals(sessionId))).getSingle();
        final existing = await _seRows(sessionId);
        final previous = await previousPerformance(
          exerciseId,
          equipmentId,
          before: session.status == 'active' ? null : fromMs(session.startedAt),
          excludeSessionId: sessionId,
        );
        final id = newId();
        final now = _now;
        await _db.into(_db.sessionExercises).insert(SessionExercisesCompanion.insert(
              id: id,
              sessionId: sessionId,
              exerciseId: exerciseId,
              equipmentId: Value(equipmentId),
              sortKey: SortKey.after(existing.lastOrNull?.sortKey),
              exerciseNameSnapshot: exercise.customName ?? exercise.name,
              equipmentNameSnapshot: Value(await _equipmentName(equipmentId)),
              trackingTypeSnapshot: exercise.trackingType,
              createdAt: now,
              updatedAt: now,
            ));
        final types = previous == null || previous.sets.isEmpty
            ? [SetType.working]
            : [for (final s in previous.sets) s.setType];
        final keys = SortKey.spread(types.length);
        await _db.batch((b) => b.insertAll(_db.workoutSets, [
              for (var i = 0; i < types.length; i++)
                WorkoutSetsCompanion.insert(
                  id: newId(),
                  sessionExerciseId: id,
                  sortKey: keys[i],
                  setType: types[i].dbValue,
                  createdAt: now,
                  updatedAt: now,
                ),
            ]));
        await _touchSession(sessionId);
        return id;
      });

  @override
  Future<void> changeEquipment(String sessionExerciseId, String? equipmentId) => _db.transaction(() async {
        final name = await _equipmentName(equipmentId);
        await (_db.update(_db.sessionExercises)..where((t) => t.id.equals(sessionExerciseId))).write(
          SessionExercisesCompanion(
            equipmentId: Value(equipmentId),
            equipmentNameSnapshot: Value(name),
            updatedAt: Value(_now),
          ),
        );
        await _touchByEntry(sessionExerciseId);
      });

  @override
  Future<void> moveExercise(String sessionExerciseId, int newIndex) => _db.transaction(() async {
        final row = await _seRow(sessionExerciseId);
        final others = (await _seRows(row.sessionId)).where((r) => r.id != sessionExerciseId).toList();
        final i = newIndex.clamp(0, others.length);
        final key = SortKey.between(
          i == 0 ? null : others[i - 1].sortKey,
          i == others.length ? null : others[i].sortKey,
        );
        await (_db.update(_db.sessionExercises)..where((t) => t.id.equals(sessionExerciseId)))
            .write(SessionExercisesCompanion(sortKey: Value(key), updatedAt: Value(_now)));
        await _touchSession(row.sessionId);
      });

  @override
  Future<SessionExercise> removeExercise(String sessionExerciseId) => _db.transaction(() async {
        final row = await _seRow(sessionExerciseId);
        final sets = await (_db.select(_db.workoutSets)
              ..where((t) => t.sessionExerciseId.equals(sessionExerciseId))
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
            .get();
        final snapshot = sessionExerciseFromRow(row, sets.map(setFromRow).toList());
        await (_db.delete(_db.sessionExercises)..where((t) => t.id.equals(sessionExerciseId))).go();
        await _cleanSupersetOf(row.sessionId, row.supersetKey);
        await _touchSession(row.sessionId);
        return snapshot;
      });

  @override
  Future<void> restoreExercise(SessionExercise s) => _db.transaction(() async {
        final now = _now;
        await _db.into(_db.sessionExercises).insert(SessionExercisesCompanion.insert(
              id: s.id,
              sessionId: s.sessionId,
              exerciseId: s.exerciseId,
              equipmentId: Value(s.equipmentId),
              sortKey: s.sortKey,
              exerciseNameSnapshot: s.exerciseName,
              equipmentNameSnapshot: Value(s.equipmentName),
              trackingTypeSnapshot: s.trackingType.dbValue,
              supersetKey: Value(s.supersetKey),
              restSeconds: Value(s.restSeconds),
              notes: Value(s.notes),
              createdAt: now,
              updatedAt: now,
            ));
        for (final set in s.sets) {
          await _insertSet(set);
        }
        await _touchSession(s.sessionId);
      });

  /// A superset of one is no superset.
  Future<void> _cleanSupersetOf(String sessionId, String? key) async {
    if (key == null) return;
    final members = await (_db.select(_db.sessionExercises)
          ..where((t) => t.sessionId.equals(sessionId) & t.supersetKey.equals(key)))
        .get();
    if (members.length < 2) {
      await (_db.update(_db.sessionExercises)..where((t) => t.supersetKey.equals(key)))
          .write(const SessionExercisesCompanion(supersetKey: Value(null)));
    }
  }

  @override
  Future<void> supersetWithNext(String sessionExerciseId) => _db.transaction(() async {
        final row = await _seRow(sessionExerciseId);
        final all = await _seRows(row.sessionId);
        final i = all.indexWhere((r) => r.id == sessionExerciseId);
        if (i < 0 || i == all.length - 1) return;
        final next = all[i + 1];
        final key = row.supersetKey ?? next.supersetKey ?? newId();
        final ids = <String>{row.id, next.id};
        // Merge whole groups so neighbours already in a superset come along.
        for (final r in all) {
          if ((row.supersetKey != null && r.supersetKey == row.supersetKey) ||
              (next.supersetKey != null && r.supersetKey == next.supersetKey)) {
            ids.add(r.id);
          }
        }
        await (_db.update(_db.sessionExercises)..where((t) => t.id.isIn(ids)))
            .write(SessionExercisesCompanion(supersetKey: Value(key), updatedAt: Value(_now)));
        await _touchSession(row.sessionId);
      });

  @override
  Future<void> leaveSuperset(String sessionExerciseId) => _db.transaction(() async {
        final row = await _seRow(sessionExerciseId);
        await (_db.update(_db.sessionExercises)..where((t) => t.id.equals(sessionExerciseId)))
            .write(SessionExercisesCompanion(supersetKey: const Value(null), updatedAt: Value(_now)));
        await _cleanSupersetOf(row.sessionId, row.supersetKey);
        await _touchSession(row.sessionId);
      });

  @override
  Future<void> setExerciseRest(String sessionExerciseId, int? seconds) => _db.transaction(() async {
        await (_db.update(_db.sessionExercises)..where((t) => t.id.equals(sessionExerciseId)))
            .write(SessionExercisesCompanion(restSeconds: Value(seconds), updatedAt: Value(_now)));
        await _touchByEntry(sessionExerciseId);
      });

  @override
  Future<void> setExerciseNotes(String sessionExerciseId, String? notes) => _db.transaction(() async {
        await (_db.update(_db.sessionExercises)..where((t) => t.id.equals(sessionExerciseId))).write(
          SessionExercisesCompanion(
            notes: Value(notes == null || notes.trim().isEmpty ? null : notes.trim()),
            updatedAt: Value(_now),
          ),
        );
        await _touchByEntry(sessionExerciseId);
      });

  @override
  Future<void> copyPrevious(String sessionExerciseId, PreviousPerformance previous) => _db.transaction(() async {
        final sets = await (_db.select(_db.workoutSets)
              ..where((t) => t.sessionExerciseId.equals(sessionExerciseId))
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
            .get();
        final now = _now;
        var lastKey = sets.lastOrNull?.sortKey;
        for (var i = 0; i < previous.sets.length; i++) {
          final p = previous.sets[i];
          final values = WorkoutSetsCompanion(
            setType: Value(p.setType.dbValue),
            loadValue: Value(p.load?.value),
            loadUnit: Value(p.load?.unit.dbValue),
            reps: Value(p.reps),
            durationMs: Value(p.duration?.inMilliseconds),
            distanceM: Value(p.distanceM),
            updatedAt: Value(now),
          );
          if (i < sets.length) {
            if (sets[i].completedAt != null) continue; // never overwrite what was done today
            await (_db.update(_db.workoutSets)..where((t) => t.id.equals(sets[i].id))).write(values);
          } else {
            lastKey = SortKey.after(lastKey);
            await _db.into(_db.workoutSets).insert(values.copyWith(
                  id: Value(newId()),
                  sessionExerciseId: Value(sessionExerciseId),
                  sortKey: Value(lastKey),
                  createdAt: Value(now),
                ));
          }
        }
        await _touchByEntry(sessionExerciseId);
      });

  // ---------------------------------------------------------------------------------------------
  // Sets

  Future<WorkoutSetRow> _setRow(String id) =>
      (_db.select(_db.workoutSets)..where((t) => t.id.equals(id))).getSingle();

  Future<void> _insertSet(WorkoutSet s) => _db.into(_db.workoutSets).insert(WorkoutSetsCompanion.insert(
        id: s.id,
        sessionExerciseId: s.sessionExerciseId,
        sortKey: s.sortKey,
        setType: s.setType.dbValue,
        loadValue: Value(s.load?.value),
        loadUnit: Value(s.load?.unit.dbValue),
        reps: Value(s.reps),
        durationMs: Value(s.duration?.inMilliseconds),
        distanceM: Value(s.distanceM),
        rpe: Value(s.rpe),
        rir: Value(s.rir),
        completedAt: Value(s.completedAt?.ms),
        notes: Value(s.notes),
        createdAt: _now,
        updatedAt: _now,
      ));

  @override
  Future<String> addSet(String sessionExerciseId, {SetType type = SetType.working}) => _db.transaction(() async {
        final last = await (_db.select(_db.workoutSets)
              ..where((t) => t.sessionExerciseId.equals(sessionExerciseId))
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey, mode: OrderingMode.desc)])
              ..limit(1))
            .getSingleOrNull();
        final id = newId();
        final now = _now;
        await _db.into(_db.workoutSets).insert(WorkoutSetsCompanion.insert(
              id: id,
              sessionExerciseId: sessionExerciseId,
              sortKey: SortKey.after(last?.sortKey),
              setType: type.dbValue,
              createdAt: now,
              updatedAt: now,
            ));
        await _touchByEntry(sessionExerciseId);
        return id;
      });

  @override
  Future<String> duplicateSet(String setId) => _db.transaction(() async {
        final src = await _setRow(setId);
        final next = await (_db.select(_db.workoutSets)
              ..where((t) => t.sessionExerciseId.equals(src.sessionExerciseId) & t.sortKey.isBiggerThanValue(src.sortKey))
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey)])
              ..limit(1))
            .getSingleOrNull();
        final id = newId();
        final now = _now;
        await _db.into(_db.workoutSets).insert(WorkoutSetsCompanion.insert(
              id: id,
              sessionExerciseId: src.sessionExerciseId,
              sortKey: SortKey.between(src.sortKey, next?.sortKey),
              setType: src.setType,
              loadValue: Value(src.loadValue),
              loadUnit: Value(src.loadUnit),
              reps: Value(src.reps),
              durationMs: Value(src.durationMs),
              distanceM: Value(src.distanceM),
              rpe: Value(src.rpe),
              rir: Value(src.rir),
              createdAt: now,
              updatedAt: now,
            ));
        await _touchByEntry(src.sessionExerciseId);
        return id;
      });

  WorkoutSetsCompanion _patch(SetPatch p) {
    Value<T?> v<T extends Object>(T? value, bool clear) =>
        clear ? Value<T?>(null) : (value == null ? const Value.absent() : Value<T?>(value));
    return WorkoutSetsCompanion(
      setType: p.setType == null ? const Value.absent() : Value(p.setType!.dbValue),
      loadValue: v(p.load?.value, p.clearLoad),
      loadUnit: v(p.load?.unit.dbValue, p.clearLoad),
      reps: v(p.reps, p.clearReps),
      durationMs: v(p.duration?.inMilliseconds, p.clearDuration),
      distanceM: v(p.distanceM, p.clearDistance),
      rpe: v(p.rpe, p.clearRpe),
      rir: v(p.rir, p.clearRir),
      notes: v(p.notes == null || p.notes!.trim().isEmpty ? null : p.notes!.trim(), p.clearNotes || (p.notes != null && p.notes!.trim().isEmpty)),
      updatedAt: Value(_now),
    );
  }

  @override
  Future<void> updateSet(String setId, SetPatch patch) => _db.transaction(() async {
        await (_db.update(_db.workoutSets)..where((t) => t.id.equals(setId))).write(_patch(patch));
        await _touchBySet(setId);
      });

  @override
  Future<void> completeSet(String setId, {SetPatch? patch}) => _db.transaction(() async {
        await (_db.update(_db.workoutSets)..where((t) => t.id.equals(setId)))
            .write(_patch(patch ?? const SetPatch()).copyWith(completedAt: Value(_now)));
        await _touchBySet(setId);
      });

  @override
  Future<void> uncompleteSet(String setId) => _db.transaction(() async {
        await (_db.update(_db.workoutSets)..where((t) => t.id.equals(setId)))
            .write(WorkoutSetsCompanion(completedAt: const Value(null), updatedAt: Value(_now)));
        await _touchBySet(setId);
      });

  @override
  Future<WorkoutSet> removeSet(String setId) => _db.transaction(() async {
        final row = await _setRow(setId);
        await (_db.delete(_db.workoutSets)..where((t) => t.id.equals(setId))).go();
        await _touchByEntry(row.sessionExerciseId);
        return setFromRow(row);
      });

  @override
  Future<void> restoreSet(WorkoutSet snapshot) => _db.transaction(() async {
        await _insertSet(snapshot);
        await _touchByEntry(snapshot.sessionExerciseId);
      });

  // ---------------------------------------------------------------------------------------------
  // Previous performance

  @override
  Future<PreviousPerformance?> previousPerformance(
    String exerciseId,
    String? equipmentId, {
    DateTime? before,
    String? excludeSessionId,
  }) async {
    Future<QueryRow?> find({required bool sameEquipment}) => _db.customSelect(
          '''
          SELECT se.id AS se_id, s.id AS session_id, s.started_at AS started_at,
                 se.equipment_id AS equipment_id, se.equipment_name_snapshot AS equipment_name
          FROM session_exercises se
          JOIN workout_sessions s ON s.id = se.session_id
          WHERE se.exercise_id = ?
            ${sameEquipment ? 'AND se.equipment_id IS ?' : ''}
            AND s.status = 'finished' AND s.deleted_at IS NULL
            AND s.started_at < ? AND s.id IS NOT ?
            AND EXISTS (SELECT 1 FROM workout_sets w WHERE w.session_exercise_id = se.id AND w.completed_at IS NOT NULL)
          ORDER BY s.started_at DESC, se.sort_key DESC
          LIMIT 1
          ''',
          variables: [
            Variable.withString(exerciseId),
            if (sameEquipment) Variable<String>(equipmentId),
            Variable.withInt((before ?? _clock.now().add(const Duration(days: 1))).ms),
            Variable<String>(excludeSessionId),
          ],
        ).getSingleOrNull();

    var row = await find(sameEquipment: true);
    var same = true;
    if (row == null) {
      row = await find(sameEquipment: false);
      same = false;
    }
    if (row == null) return null;
    final sets = await (_db.select(_db.workoutSets)
          ..where((t) => t.sessionExerciseId.equals(row!.read<String>('se_id')) & t.completedAt.isNotNull())
          ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
        .get();
    return PreviousPerformance(
      sessionId: row.read<String>('session_id'),
      startedAt: fromMs(row.read<int>('started_at')),
      equipmentId: row.read<String?>('equipment_id'),
      equipmentName: row.read<String?>('equipment_name'),
      sameEquipment: same,
      sets: sets.map(setFromRow).toList(),
    );
  }

  /// The machine used for [exerciseId] most recently, for defaulting a new entry.
  Future<String?> lastUsedEquipment(String exerciseId) async {
    final row = await _db.customSelect(
      '''
      SELECT se.equipment_id AS equipment_id FROM session_exercises se
      JOIN workout_sessions s ON s.id = se.session_id
      WHERE se.exercise_id = ? AND s.deleted_at IS NULL
      ORDER BY s.started_at DESC, se.sort_key DESC LIMIT 1
      ''',
      variables: [Variable.withString(exerciseId)],
    ).getSingleOrNull();
    return row?.read<String?>('equipment_id');
  }

  // ---------------------------------------------------------------------------------------------
  // History and trash

  static const _summarySql = '''
    SELECT s.*,
      (SELECT group_concat(se.exercise_name_snapshot, char(31) ORDER BY se.sort_key)
         FROM session_exercises se WHERE se.session_id = s.id) AS names,
      (SELECT COUNT(*) FROM workout_sets w JOIN session_exercises se ON se.id = w.session_exercise_id
         WHERE se.session_id = s.id AND w.completed_at IS NOT NULL) AS done_sets,
      (SELECT COALESCE(SUM(w.load_kg * w.reps), 0) FROM workout_sets w
         JOIN session_exercises se ON se.id = w.session_exercise_id
         WHERE se.session_id = s.id AND w.completed_at IS NOT NULL AND w.set_type != 'warmup'
           AND se.tracking_type_snapshot IN ('weight_reps', 'weighted_bodyweight')) AS volume,
      ($_categoriesSql) AS categories
    FROM workout_sessions s
  ''';

  /// Category ids of a session's exercises, most-trained first (by ticked sets, then order).
  static const _categoriesSql = '''
    SELECT group_concat(cat, ',' ORDER BY n DESC, first_key) FROM (
      SELECT e.category_id AS cat, COUNT(w.id) AS n, MIN(se.sort_key) AS first_key
      FROM session_exercises se
      JOIN exercises e ON e.id = se.exercise_id
      LEFT JOIN workout_sets w ON w.session_exercise_id = se.id AND w.completed_at IS NOT NULL
      WHERE se.session_id = s.id
      GROUP BY e.category_id
    )
  ''';

  /// [_categoriesSql] for one session, for titling the active or opened workout.
  Stream<List<String>> watchSessionCategories(String sessionId) => _db
      .customSelect(
        'SELECT ($_categoriesSql) AS categories FROM workout_sessions s WHERE s.id = ?',
        variables: [Variable.withString(sessionId)],
        readsFrom: {_db.workoutSessions, _db.sessionExercises, _db.workoutSets, _db.exercises},
      )
      .watch()
      .map((rows) => _splitIds(rows.firstOrNull?.read<String?>('categories')));

  static List<String> _splitIds(String? s) => s == null || s.isEmpty ? const [] : s.split(',');

  SessionSummary _summary(QueryRow r) {
    final s = _db.workoutSessions.map(r.data);
    final names = r.read<String?>('names');
    return SessionSummary(
      id: s.id,
      title: s.title,
      startedAt: fromMs(s.startedAt),
      endedAt: s.endedAt == null ? null : fromMs(s.endedAt!),
      utcOffsetMinutes: s.utcOffsetMinutes,
      exerciseNames: names == null || names.isEmpty ? const [] : names.split(String.fromCharCode(31)),
      completedSets: r.read<int>('done_sets'),
      volumeKg: r.read<double>('volume'),
      categoryIds: _splitIds(r.read<String?>('categories')),
      deletedAt: s.deletedAt == null ? null : fromMs(s.deletedAt!),
    );
  }

  /// Re-queried only when finished workouts change, not on every set ticked in the workout in
  /// progress: with years of history the summary query is the most expensive one in the app.
  @override
  Stream<List<SessionSummary>> watchHistory() => watchFinishedWorkoutsVersion(_db).asyncMap(
        (_) async => (await _db
                .customSelect("$_summarySql WHERE s.status = 'finished' AND s.deleted_at IS NULL ORDER BY s.started_at DESC")
                .get())
            .map(_summary)
            .toList(),
      );

  @override
  Stream<List<SessionSummary>> watchTrash() => watchFinishedWorkoutsVersion(_db).asyncMap(
        (_) async => (await _db.customSelect('$_summarySql WHERE s.deleted_at IS NOT NULL ORDER BY s.deleted_at DESC').get())
            .map(_summary)
            .toList(),
      );

  /// Trashing an active workout ends it first, so restoring it never collides with a newer one.
  Future<void> _trash(String id) async {
    final now = _now;
    await _removeEmptyRows(id);
    final row = await (_db.select(_db.workoutSessions)..where((t) => t.id.equals(id))).getSingle();
    await (_db.update(_db.workoutSessions)..where((t) => t.id.equals(id))).write(WorkoutSessionsCompanion(
      status: const Value('finished'),
      endedAt: Value(row.endedAt ?? now),
      restTimerEndsAt: const Value(null),
      restTimerTotalMs: const Value(null),
      deletedAt: Value(now),
      updatedAt: Value(now),
    ));
  }

  @override
  Future<void> moveToTrash(String sessionId) => _db.transaction(() => _trash(sessionId));

  @override
  Future<void> restoreFromTrash(String sessionId) =>
      (_db.update(_db.workoutSessions)..where((t) => t.id.equals(sessionId)))
          .write(WorkoutSessionsCompanion(deletedAt: const Value(null), updatedAt: Value(_now)));

  @override
  Future<void> deletePermanently(String sessionId) =>
      (_db.delete(_db.workoutSessions)..where((t) => t.id.equals(sessionId) & t.deletedAt.isNotNull())).go();

  @override
  Future<int> purgeTrash({Duration olderThan = const Duration(days: 30)}) {
    final cutoff = _clock.now().subtract(olderThan).ms;
    return (_db.delete(_db.workoutSessions)..where((t) => t.deletedAt.isSmallerThanValue(cutoff))).go();
  }
}
