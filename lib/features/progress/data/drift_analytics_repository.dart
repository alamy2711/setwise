import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/change_signals.dart';
import '../../../core/time/clock.dart';
import '../../exercises/domain/tracking_type.dart';
import '../../../core/units/load.dart';
import '../../workout/domain/workout.dart';
import '../domain/analytics.dart';
import '../domain/e1rm.dart';
import '../domain/records.dart';

/// Analytics as SQL aggregates over the indexed workout tables (D1, D6). Nothing here is stored;
/// everything is recomputed from sets, so editing an old workout can't leave stale numbers.
class DriftAnalyticsRepository implements AnalyticsRepository {
  DriftAnalyticsRepository(this._db);

  final AppDatabase _db;

  /// Finished, live workouts.
  static const _finished = "s.status = 'finished' AND s.deleted_at IS NULL";

  /// Completed sets that count as work.
  static const _work = "w.completed_at IS NOT NULL AND w.set_type != 'warmup'";

  /// Only tracking types whose load is work count toward volume (see [countsVolume]).
  static const _volume =
      "TOTAL(CASE WHEN se.tracking_type_snapshot IN ('weight_reps', 'weighted_bodyweight') THEN w.load_kg * w.reps END)";

  /// The local wall-clock start, as epoch ms of a UTC date with the same fields.
  static const _local = '(s.started_at + s.utc_offset_minutes * 60000)';

  /// UTC offsets run from −12 h to +14 h. Bounding `started_at` by the range widened by that much
  /// lets SQLite use the `started_at` index before the exact local-time test.
  static const _slackMs = 14 * 3600 * 1000;

  ({String sql, List<Variable<Object>> vars}) _range(DateTime? from, DateTime? to) {
    final parts = <String>[];
    final vars = <Variable<Object>>[];
    if (from != null) {
      parts.add('s.started_at >= ? AND $_local >= ?');
      vars.addAll([Variable.withInt(from.ms - _slackMs), Variable.withInt(from.ms)]);
    }
    if (to != null) {
      parts.add('s.started_at < ? AND $_local < ?');
      vars.addAll([Variable.withInt(to.ms + _slackMs), Variable.withInt(to.ms)]);
    }
    return (sql: parts.isEmpty ? '' : ' AND ${parts.join(' AND ')}', vars: vars);
  }

  @override
  Stream<String> watchVersion() => watchFinishedWorkoutsVersion(_db);

  @override
  Future<DateTime?> firstWorkoutLocal() async {
    final row = await _db.customSelect('SELECT MIN($_local) AS t FROM workout_sessions s WHERE $_finished').getSingle();
    final t = row.read<int?>('t');
    return t == null ? null : DateTime.fromMillisecondsSinceEpoch(t, isUtc: true);
  }

  @override
  Future<List<SessionStat>> sessionStats({DateTime? from, DateTime? to}) async {
    final r = _range(from, to);
    final rows = await _db.customSelect(
      '''
      SELECT s.id, s.started_at, s.ended_at, s.utc_offset_minutes,
        COUNT(w.id) AS sets, TOTAL(w.reps) AS reps, $_volume AS volume
      FROM workout_sessions s
      LEFT JOIN session_exercises se ON se.session_id = s.id
      LEFT JOIN workout_sets w ON w.session_exercise_id = se.id AND $_work
      WHERE $_finished${r.sql}
      GROUP BY s.id
      ORDER BY s.started_at
      ''',
      variables: r.vars,
    ).get();
    return [
      for (final row in rows)
        SessionStat(
          id: row.read<String>('id'),
          startedAt: fromMs(row.read<int>('started_at')),
          utcOffsetMinutes: row.read<int>('utc_offset_minutes'),
          endedAt: row.read<int?>('ended_at') == null ? null : fromMs(row.read<int>('ended_at')),
          sets: row.read<int>('sets'),
          reps: row.read<double>('reps').round(),
          volumeKg: row.read<double>('volume'),
        ),
    ];
  }

  @override
  Future<List<MuscleShare>> muscleSets({DateTime? from, DateTime? to}) async {
    final r = _range(from, to);
    final rows = await _db.customSelect(
      '''
      SELECT em.muscle_id AS muscle, m.region AS region,
        TOTAL(CASE em.role WHEN 'primary' THEN 1.0 ELSE 0.5 END) AS sets
      FROM workout_sessions s
      JOIN session_exercises se ON se.session_id = s.id
      JOIN workout_sets w ON w.session_exercise_id = se.id
      JOIN exercise_muscles em ON em.exercise_id = se.exercise_id
      JOIN muscle_groups m ON m.id = em.muscle_id
      WHERE $_finished AND $_work${r.sql}
      GROUP BY em.muscle_id
      ORDER BY sets DESC, m.sort_key
      ''',
      variables: r.vars,
    ).get();
    return [
      for (final row in rows)
        MuscleShare(muscleId: row.read<String>('muscle'), region: row.read<String>('region'), sets: row.read<double>('sets')),
    ];
  }

  @override
  Future<List<ExerciseCount>> exerciseCounts({DateTime? from, DateTime? to, int limit = 5}) async {
    final r = _range(from, to);
    final rows = await _db.customSelect(
      '''
      SELECT se.exercise_id AS id, COALESCE(e.custom_name, e.name) AS name,
        COUNT(w.id) AS sets, COUNT(DISTINCT s.id) AS sessions
      FROM workout_sessions s
      JOIN session_exercises se ON se.session_id = s.id
      JOIN workout_sets w ON w.session_exercise_id = se.id
      JOIN exercises e ON e.id = se.exercise_id
      WHERE $_finished AND $_work${r.sql}
      GROUP BY se.exercise_id
      ORDER BY sets DESC, sessions DESC, name
      LIMIT ?
      ''',
      variables: [...r.vars, Variable.withInt(limit)],
    ).get();
    return [
      for (final row in rows)
        ExerciseCount(
          exerciseId: row.read<String>('id'),
          name: row.read<String>('name'),
          sets: row.read<int>('sets'),
          sessions: row.read<int>('sessions'),
        ),
    ];
  }

  @override
  Future<List<E1rmSample>> e1rmSamples(E1rmFormula formula, {DateTime? from, DateTime? to}) async {
    final r = _range(from, to);
    final rows = await _db.customSelect(
      '''
      SELECT se.exercise_id AS exercise_id, COALESCE(e.custom_name, e.name) AS name,
        se.equipment_id AS equipment_id, MAX(se.equipment_name_snapshot) AS equipment_name,
        $_local AS local_ms, MAX(${formula.sql('w.load_kg', 'w.reps')}) AS e1rm
      FROM workout_sessions s
      JOIN session_exercises se ON se.session_id = s.id
      JOIN workout_sets w ON w.session_exercise_id = se.id
      JOIN exercises e ON e.id = se.exercise_id
      WHERE $_finished AND $_work AND se.tracking_type_snapshot = 'weight_reps'${r.sql}
      GROUP BY s.id, se.exercise_id, se.equipment_id
      HAVING e1rm IS NOT NULL
      ''',
      variables: r.vars,
    ).get();
    return [
      for (final row in rows)
        E1rmSample(
          exerciseId: row.read<String>('exercise_id'),
          exerciseName: row.read<String>('name'),
          equipmentId: row.read<String?>('equipment_id'),
          equipmentName: row.read<String?>('equipment_name'),
          localStart: DateTime.fromMillisecondsSinceEpoch(row.read<int>('local_ms'), isUtc: true),
          e1rmKg: row.read<double>('e1rm'),
        ),
    ];
  }

  /// WHERE clauses shared by [scopeSessions] and [priorBests].
  ({String sql, List<Variable<Object>> vars}) _scopeFilter({
    String? exerciseId,
    String? equipmentId,
    bool matchEquipment = false,
    DateTime? before,
    String? excludeSessionId,
    DateTime? fromLocal,
    DateTime? toLocal,
    Set<String>? exerciseIds,
  }) {
    final where = <String>[_finished, _work];
    final vars = <Variable<Object>>[];
    if (exerciseId != null) {
      where.add('se.exercise_id = ?');
      vars.add(Variable.withString(exerciseId));
    }
    if (exerciseIds != null) {
      where.add(exerciseIds.isEmpty ? '0' : 'se.exercise_id IN (${List.filled(exerciseIds.length, '?').join(', ')})');
      vars.addAll(exerciseIds.map(Variable.withString));
    }
    if (matchEquipment) {
      if (equipmentId == null) {
        where.add('se.equipment_id IS NULL');
      } else {
        where.add('se.equipment_id = ?');
        vars.add(Variable.withString(equipmentId));
      }
    }
    if (before != null) {
      where.add('s.started_at < ?');
      vars.add(Variable.withInt(before.ms));
    }
    if (excludeSessionId != null) {
      where.add('s.id != ?');
      vars.add(Variable.withString(excludeSessionId));
    }
    final r = _range(fromLocal, toLocal);
    return (sql: where.join(' AND ') + r.sql, vars: [...vars, ...r.vars]);
  }

  static const _joins = '''
      FROM workout_sets w
      JOIN session_exercises se ON se.id = w.session_exercise_id
      JOIN workout_sessions s ON s.id = se.session_id''';

  @override
  Future<List<ScopeSession>> scopeSessions({
    String? exerciseId,
    String? equipmentId,
    bool matchEquipment = false,
    DateTime? before,
    String? excludeSessionId,
    DateTime? fromLocal,
    DateTime? toLocal,
  }) async {
    final f = _scopeFilter(
      exerciseId: exerciseId,
      equipmentId: equipmentId,
      matchEquipment: matchEquipment,
      before: before,
      excludeSessionId: excludeSessionId,
      fromLocal: fromLocal,
      toLocal: toLocal,
    );
    // Only the columns calculations need: with years of history this query moves tens of
    // thousands of rows, and reading whole rows doubled its cost.
    final rows = await _db.customSelect(
      '''
      SELECT w.id, w.session_exercise_id AS se_id, w.sort_key, w.set_type, w.load_value, w.load_unit, w.reps,
        w.duration_ms, w.distance_m, w.completed_at,
        s.id AS session, s.started_at, s.utc_offset_minutes AS offset_min,
        se.exercise_id AS exercise, se.exercise_name_snapshot AS exercise_name,
        se.equipment_id AS equipment, se.equipment_name_snapshot AS equipment_name,
        se.tracking_type_snapshot AS tracking
      $_joins
      WHERE ${f.sql}
      ORDER BY s.started_at, s.id, se.sort_key, w.sort_key
      ''',
      variables: f.vars,
    ).get();

    // One scope session per (workout, exercise, machine): an exercise added twice to the same
    // workout on the same machine is one entry, its sets in order.
    final out = <ScopeSession>[];
    final index = <(String, String, String?), List<WorkoutSet>>{};
    for (final row in rows) {
      final d = row.data;
      final key = (d['session']! as String, d['exercise']! as String, d['equipment'] as String?);
      var sets = index[key];
      if (sets == null) {
        sets = <WorkoutSet>[];
        index[key] = sets;
        out.add(ScopeSession(
          sessionId: key.$1,
          startedAt: fromMs(d['started_at']! as int),
          utcOffsetMinutes: d['offset_min']! as int,
          exerciseId: key.$2,
          exerciseName: d['exercise_name']! as String,
          equipmentId: key.$3,
          equipmentName: d['equipment_name'] as String?,
          trackingType: TrackingType.fromDb(d['tracking']! as String),
          sets: sets,
        ));
      }
      final loadValue = (d['load_value'] as num?)?.toDouble();
      final unit = d['load_unit'] as String?;
      final durationMs = d['duration_ms'] as int?;
      sets.add(WorkoutSet(
        id: d['id']! as String,
        sessionExerciseId: d['se_id']! as String,
        sortKey: d['sort_key']! as String,
        setType: SetType.fromDb(d['set_type']! as String),
        load: loadValue == null || unit == null ? null : Load(loadValue, LoadUnit.fromDb(unit)),
        reps: d['reps'] as int?,
        duration: durationMs == null ? null : Duration(milliseconds: durationMs),
        distanceM: (d['distance_m'] as num?)?.toDouble(),
        completedAt: fromMs(d['completed_at']! as int),
      ));
    }
    return out;
  }

  @override
  Future<Map<(String, String?), PriorBests>> priorBests(
    E1rmFormula formula, {
    String? exerciseId,
    String? equipmentId,
    bool matchEquipment = false,
    DateTime? before,
    String? excludeSessionId,
    DateTime? beforeLocal,
    Set<String>? exerciseIds,
  }) async {
    final f = _scopeFilter(
      exerciseId: exerciseId,
      equipmentId: equipmentId,
      matchEquipment: matchEquipment,
      before: before,
      excludeSessionId: excludeSessionId,
      toLocal: beforeLocal,
      exerciseIds: exerciseIds,
    );
    final groups = await _db.customSelect(
      '''
      SELECT se.exercise_id AS exercise, se.equipment_id AS equipment, se.tracking_type_snapshot AS tracking,
        w.reps AS reps, COALESCE(w.load_unit = 'level', 0) AS level,
        MAX(CASE WHEN w.load_unit = 'level' THEN w.load_value ELSE w.load_kg END) AS max_load,
        MAX(w.load_value IS NULL) AS no_load, MAX(w.duration_ms) AS max_duration, MAX(w.distance_m) AS max_distance
      $_joins
      WHERE ${f.sql}
      GROUP BY se.exercise_id, se.equipment_id, se.tracking_type_snapshot, w.reps, COALESCE(w.load_unit = 'level', 0)
      ''',
      variables: f.vars,
    ).get();
    final perScope = await _db.customSelect(
      '''
      SELECT exercise, equipment, COUNT(*) AS sessions, MAX(volume) AS best_volume FROM (
        SELECT se.exercise_id AS exercise, se.equipment_id AS equipment, $_volume AS volume
        $_joins
        WHERE ${f.sql}
        GROUP BY s.id, se.exercise_id, se.equipment_id
      ) GROUP BY exercise, equipment
      ''',
      variables: f.vars,
    ).get();

    final rows = <(String, String?), List<PriorRow>>{};
    for (final g in groups) {
      final d = g.data;
      rows.putIfAbsent((d['exercise']! as String, d['equipment'] as String?), () => []).add(PriorRow(
            trackingType: TrackingType.fromDb(d['tracking']! as String),
            reps: d['reps'] as int?,
            level: d['level'] == 1,
            maxLoad: (d['max_load'] as num?)?.toDouble(),
            hasNoLoad: d['no_load'] == 1,
            maxDurationMs: d['max_duration'] as int?,
            maxDistanceM: (d['max_distance'] as num?)?.toDouble(),
          ));
    }
    return {
      for (final p in perScope)
        (p.data['exercise']! as String, p.data['equipment'] as String?): PriorBests.fromRows(
          rows[(p.data['exercise']! as String, p.data['equipment'] as String?)] ?? const [],
          bestVolumeKg: (p.data['best_volume'] as num?)?.toDouble(),
          sessions: p.data['sessions']! as int,
          formula: formula,
        ),
    };
  }

  @override
  Future<List<TrainedExercise>> trainedExercises() async {
    final rows = await _db.customSelect(
      '''
      SELECT se.exercise_id AS id, COALESCE(e.custom_name, e.name) AS name, e.tracking_type AS tracking,
        -- With a single MAX(), SQLite takes bare columns from the row that holds the maximum.
        MAX(s.started_at) AS last_started, s.utc_offset_minutes AS last_offset, COUNT(DISTINCT s.id) AS sessions
      FROM workout_sessions s
      JOIN session_exercises se ON se.session_id = s.id
      JOIN exercises e ON e.id = se.exercise_id
      WHERE $_finished
        AND EXISTS (SELECT 1 FROM workout_sets w WHERE w.session_exercise_id = se.id AND w.completed_at IS NOT NULL)
      GROUP BY se.exercise_id
      ORDER BY last_started DESC
      ''',
    ).get();
    return [
      for (final row in rows)
        TrainedExercise(
          exerciseId: row.read<String>('id'),
          name: row.read<String>('name'),
          trackingType: TrackingType.fromDb(row.read<String>('tracking')),
          lastStartedAt: fromMs(row.read<int>('last_started')),
          lastUtcOffsetMinutes: row.read<int?>('last_offset') ?? 0,
          sessions: row.read<int>('sessions'),
        ),
    ];
  }
}
