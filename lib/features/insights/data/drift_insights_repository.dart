import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/time/clock.dart';
import '../../progress/domain/analytics.dart';
import '../../progress/domain/e1rm.dart';
import '../../progress/domain/period.dart';
import '../../progress/domain/records.dart';
import '../domain/insight.dart';
import '../domain/insight_rules.dart';

/// Loads the insight rules' snapshot with one bounded query per kind of data, and stores
/// dismissals (D23). Workout figures follow the analytics rules (finished, live workouts;
/// completed sets that aren't warm-ups) and reuse [AnalyticsRepository] where it already has the
/// query.
class DriftInsightsRepository implements InsightsRepository {
  DriftInsightsRepository(this._db, this._analytics, this._clock);

  final AppDatabase _db;
  final AnalyticsRepository _analytics;
  final Clock _clock;

  static const _finished = "s.status = 'finished' AND s.deleted_at IS NULL";
  static const _work = "w.completed_at IS NOT NULL AND w.set_type != 'warmup'";
  static const _local = '(s.started_at + s.utc_offset_minutes * 60000)';

  /// UTC offsets run from −12 h to +14 h; widening the bounds by that much lets SQLite use the
  /// `started_at` index before the exact local-time test (as in the analytics repository).
  static const _slackMs = 14 * 3600 * 1000;

  static const _weekMs = 7 * 24 * 3600 * 1000;

  /// Local window [from, to) as SQL over `s`, using the `started_at` index.
  static ({String sql, List<Variable<Object>> vars}) _range(DateTime from, DateTime to) => (
        sql: 's.started_at >= ? AND s.started_at < ? AND $_local >= ? AND $_local < ?',
        vars: [
          Variable.withInt(from.millisecondsSinceEpoch - _slackMs),
          Variable.withInt(to.millisecondsSinceEpoch + _slackMs),
          Variable.withInt(from.millisecondsSinceEpoch),
          Variable.withInt(to.millisecondsSinceEpoch),
        ],
      );

  /// The last [_priorBests] result and what it depended on.
  ({String key, Map<(String, String?), PriorBests> bests})? _prior;

  /// Bests from before this week (the overview's seeded record path, D13). This is the one query
  /// whose cost follows the history rather than a window, so its result is kept in memory while
  /// nothing before the week changes: a cheap aggregate over the earlier sessions (every edit
  /// bumps a session's `updated_at`, D14) tells. Nothing is stored (D6).
  Future<Map<(String, String?), PriorBests>> _priorBests(
    E1rmFormula formula,
    DateTime weekStart,
    Set<String> exercises,
  ) async {
    final version = await _db.customSelect(
      "SELECT COUNT(*) || ':' || COALESCE(SUM(updated_at), 0) || ':' || COALESCE(SUM(ended_at), 0) || ':' || "
      "COALESCE(SUM(deleted_at), 0) AS v FROM workout_sessions WHERE status = 'finished' AND started_at < ?",
      // Widened like the range bounds, so any session that can fall before the week is covered.
      variables: [Variable.withInt(weekStart.millisecondsSinceEpoch + _slackMs)],
    ).getSingle();
    final key = [
      formula.dbValue,
      weekStart.millisecondsSinceEpoch,
      version.read<String>('v'),
      ...(exercises.toList()..sort()),
    ].join('|');
    final cached = _prior;
    if (cached != null && cached.key == key) return cached.bests;
    final bests = await _analytics.priorBests(formula, beforeLocal: weekStart, exerciseIds: exercises);
    _prior = (key: key, bests: bests);
    return bests;
  }

  @override
  Future<InsightSnapshot> loadSnapshot({required DateTime today, required E1rmFormula formula}) async {
    final day = wallDay(today);
    final end = day.add(const Duration(days: 1));
    final weekStart = Period.containing(PeriodKind.week, day).start!;

    final weekSessions = await _analytics.scopeSessions(fromLocal: weekStart, toLocal: end);
    final weekPrior = weekSessions.isEmpty
        ? const <(String, String?), PriorBests>{}
        : await _priorBests(formula, weekStart, {for (final s in weekSessions) s.exerciseId});

    const workoutDays = InsightThresholds.volumeBaselineWeeks * 7 + 7;
    const gapDays = InsightThresholds.gapBaselineWeeks * 7 + InsightThresholds.gapRecentDays;
    final workouts = await _analytics.sessionStats(
      from: end.subtract(Duration(days: math.max(workoutDays, InsightThresholds.gapRecentDays))),
      to: end,
    );

    return InsightSnapshot(
      today: day,
      formula: formula,
      e1rm: await _e1rmWorkouts(
        formula,
        end.subtract(
          const Duration(days: 7 * (InsightThresholds.plateauRecentWeeks + InsightThresholds.plateauBaselineWeeks)),
        ),
        end,
      ),
      weekSessions: weekSessions,
      weekPrior: weekPrior,
      workouts: workouts,
      muscleWeeks: await _muscleWeeks(
        end.subtract(Duration(days: math.max(gapDays, InsightThresholds.balanceDays))),
        end,
      ),
      muscles: await _muscles(),
      sleep: await _sleep(
        end.subtract(const Duration(days: InsightThresholds.sleepRecentDays + InsightThresholds.sleepBaselineDays)),
        day,
      ),
    );
  }

  /// Best e1RM per workout per (exercise, machine) in the window: weight × reps exercises, mass
  /// loads (a `level` load has no `load_kg`, so the estimate is NULL), work sets only.
  Future<List<E1rmWorkout>> _e1rmWorkouts(E1rmFormula formula, DateTime from, DateTime to) async {
    final r = _range(from, to);
    final rows = await _db.customSelect(
      '''
      SELECT s.id AS session, se.exercise_id AS exercise, se.equipment_id AS equipment,
        COALESCE(e.custom_name, e.name) AS exercise_name, q.name AS equipment_name, $_local AS local_ms,
        -- With a single MAX(), SQLite takes the bare columns (the set) from the row that holds it.
        MAX(${formula.sql('w.load_kg', 'w.reps')}) AS e1rm, w.load_kg AS kg, w.reps AS reps
      FROM workout_sessions s
      JOIN session_exercises se ON se.session_id = s.id
      JOIN workout_sets w ON w.session_exercise_id = se.id
      JOIN exercises e ON e.id = se.exercise_id
      LEFT JOIN equipment q ON q.id = se.equipment_id
      WHERE $_finished AND $_work AND se.tracking_type_snapshot = 'weight_reps' AND ${r.sql}
      GROUP BY s.id, se.exercise_id, se.equipment_id
      HAVING e1rm IS NOT NULL
      ORDER BY s.started_at
      ''',
      variables: r.vars,
    ).get();
    return [
      for (final row in rows)
        E1rmWorkout(
          sessionId: row.read<String>('session'),
          exerciseId: row.read<String>('exercise'),
          exerciseName: row.read<String>('exercise_name'),
          equipmentId: row.read<String?>('equipment'),
          equipmentName: row.read<String?>('equipment_name'),
          local: DateTime.fromMillisecondsSinceEpoch(row.read<int>('local_ms'), isUtc: true),
          e1rmKg: row.read<double>('e1rm'),
          loadKg: row.read<double>('kg'),
          reps: row.read<int>('reps'),
        ),
    ];
  }

  /// Sets per muscle per 7-day week ending at [to], counted as in the muscle distribution.
  Future<List<MuscleWeekRow>> _muscleWeeks(DateTime from, DateTime to) async {
    final r = _range(from, to);
    final rows = await _db.customSelect(
      '''
      SELECT em.muscle_id AS muscle, (? - 1 - $_local) / $_weekMs AS ago,
        TOTAL(CASE em.role WHEN 'primary' THEN 1.0 ELSE 0.5 END) AS sets, MAX($_local) AS last_ms
      FROM workout_sessions s
      JOIN session_exercises se ON se.session_id = s.id
      JOIN workout_sets w ON w.session_exercise_id = se.id
      JOIN exercise_muscles em ON em.exercise_id = se.exercise_id
      WHERE $_finished AND $_work AND ${r.sql}
      GROUP BY em.muscle_id, ago
      ''',
      variables: [Variable.withInt(to.millisecondsSinceEpoch), ...r.vars],
    ).get();
    return [
      for (final row in rows)
        MuscleWeekRow(
          muscleId: row.read<String>('muscle'),
          weeksAgo: row.read<int>('ago'),
          sets: row.read<double>('sets'),
          lastLocal: DateTime.fromMillisecondsSinceEpoch(row.read<int>('last_ms'), isUtc: true),
        ),
    ];
  }

  Future<List<MuscleInfo>> _muscles() async {
    final rows = await _db.customSelect('SELECT id, name FROM muscle_groups ORDER BY sort_key').get();
    return [for (final r in rows) MuscleInfo(id: r.read<String>('id'), name: r.read<String>('name'))];
  }

  /// Nights with sleep logged from [from] to [last] (local dates, both included).
  Future<List<SleepNight>> _sleep(DateTime from, DateTime last) async {
    final rows = await _db.customSelect(
      'SELECT day, sleep_minutes FROM daily_checkins '
      'WHERE day >= ? AND day <= ? AND sleep_minutes IS NOT NULL ORDER BY day',
      variables: [Variable.withString(_key(from)), Variable.withString(_key(last))],
    ).get();
    return [for (final r in rows) SleepNight(day: r.read<String>('day'), minutes: r.read<int>('sleep_minutes'))];
  }

  static String _key(DateTime d) => dayKey(DateTime(d.year, d.month, d.day));

  @override
  Stream<String> watchCheckinsVersion() => _db
      // Its own SQL text: Drift shares stream queries by SQL and variables, ignoring readsFrom.
      .customSelect(
        "SELECT COUNT(*) || ':' || COALESCE(SUM(updated_at), 0) || ':' || COALESCE(SUM(sleep_minutes), 0) "
        'AS insight_checkins FROM daily_checkins',
        readsFrom: {_db.dailyCheckins},
      )
      .watch()
      .map((rows) => rows.single.read<String>('insight_checkins'))
      .distinct();

  @override
  Stream<Map<String, String>> watchDismissals() => _db
      .customSelect('SELECT key, fingerprint FROM insight_dismissals ORDER BY key', readsFrom: {_db.insightDismissals})
      .watch()
      .map((rows) => {for (final r in rows) r.read<String>('key'): r.read<String>('fingerprint')});

  @override
  Future<void> dismiss(Insight insight) => _db.into(_db.insightDismissals).insertOnConflictUpdate(
        InsightDismissalsCompanion.insert(
          key: insight.key,
          fingerprint: insight.fingerprint,
          dismissedAt: _clock.now().ms,
        ),
      );

  @override
  Future<void> restore(String key) => (_db.delete(_db.insightDismissals)..where((d) => d.key.equals(key))).go();
}
