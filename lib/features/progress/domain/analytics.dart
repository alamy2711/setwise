import 'dart:math' as math;

import '../../../core/units/load.dart';
import '../../exercises/domain/tracking_type.dart';
import '../../workout/domain/workout.dart';
import 'e1rm.dart';
import 'period.dart';
import 'records.dart';

// -----------------------------------------------------------------------------------------------
// One exercise over time

/// What an exercise's chart can show. Which ones apply depends on the tracking type.
enum ProgressMetric { e1rm, weight, reps, volume, duration, distance }

List<ProgressMetric> metricsFor(TrackingType t) => switch (t) {
      TrackingType.weightReps => const [ProgressMetric.e1rm, ProgressMetric.weight, ProgressMetric.reps, ProgressMetric.volume],
      TrackingType.weightedBodyweight => const [ProgressMetric.weight, ProgressMetric.reps, ProgressMetric.volume],
      TrackingType.bodyweightReps || TrackingType.repsOnly || TrackingType.assistedBodyweight => const [ProgressMetric.reps],
      TrackingType.duration => const [ProgressMetric.duration],
      TrackingType.weightDuration => const [ProgressMetric.weight, ProgressMetric.duration],
      TrackingType.distanceDuration => const [ProgressMetric.distance, ProgressMetric.duration],
    };

/// One workout's numbers for one exercise on one machine: a point on the progress chart.
class ProgressPoint {
  const ProgressPoint({
    required this.session,
    required this.volumeKg,
    required this.totalReps,
    required this.workSets,
    this.e1rmKg,
    this.e1rmSet,
    this.topKg,
    this.topSet,
    this.topLevel,
    this.topLevelSet,
    this.topReps,
    this.topRepsSet,
    this.longest,
    this.longestSet,
    this.longestDistanceM,
    this.longestDistanceSet,
  });

  factory ProgressPoint.of(ScopeSession s, E1rmFormula formula) {
    double? e1rm, topKg, topLevel, distance;
    WorkoutSet? e1rmSet, topSet, topLevelSet, repsSet, longestSet, distanceSet;
    int? topReps;
    Duration? longest;
    var volume = 0.0;
    var reps = 0;
    var count = 0;
    for (final set in s.workSets) {
      count++;
      final load = set.load;
      final kg = load?.kg;
      final r = set.reps;
      if (r != null) reps += r;
      final repsOk = !s.trackingType.usesReps || (r != null && r > 0);
      if (kg != null && kg > 0 && repsOk && (topKg == null || kg > topKg || (kg == topKg && (r ?? 0) > (topSet?.reps ?? 0)))) {
        topKg = kg;
        topSet = set;
      }
      if (load?.unit == LoadUnit.level && repsOk && (topLevel == null || load!.value > topLevel)) {
        topLevel = load!.value;
        topLevelSet = set;
      }
      if (countsE1rm(s.trackingType) && kg != null && r != null) {
        final e = formula.estimate(kg, r);
        if (e != null && (e1rm == null || e > e1rm)) {
          e1rm = e;
          e1rmSet = set;
        }
      }
      if (r != null && r > 0 && (topReps == null || r > topReps)) {
        topReps = r;
        repsSet = set;
      }
      if (countsVolume(s.trackingType) && kg != null && r != null) volume += kg * r;
      if (set.duration != null && (longest == null || set.duration! > longest)) {
        longest = set.duration;
        longestSet = set;
      }
      if (set.distanceM != null && (distance == null || set.distanceM! > distance)) {
        distance = set.distanceM;
        distanceSet = set;
      }
    }
    return ProgressPoint(
      session: s,
      volumeKg: volume,
      totalReps: reps,
      workSets: count,
      e1rmKg: e1rm,
      e1rmSet: e1rmSet,
      topKg: topKg,
      topSet: topSet,
      topLevel: topLevel,
      topLevelSet: topLevelSet,
      topReps: topReps,
      topRepsSet: repsSet,
      longest: longest,
      longestSet: longestSet,
      longestDistanceM: distance,
      longestDistanceSet: distanceSet,
    );
  }

  final ScopeSession session;
  final double? e1rmKg;
  final WorkoutSet? e1rmSet;

  /// Heaviest mass load, in kg.
  final double? topKg;
  final WorkoutSet? topSet;

  /// Heaviest pin position, for machines loaded by level.
  final double? topLevel;
  final WorkoutSet? topLevelSet;
  final int? topReps;
  final WorkoutSet? topRepsSet;
  final double volumeKg;
  final int totalReps;
  final int workSets;
  final Duration? longest;
  final WorkoutSet? longestSet;
  final double? longestDistanceM;
  final WorkoutSet? longestDistanceSet;

  /// The chart value for [metric]. Weight is in kg, or the level number when [level] is true.
  double? value(ProgressMetric metric, {bool level = false}) => switch (metric) {
        ProgressMetric.e1rm => e1rmKg,
        ProgressMetric.weight => level ? topLevel : topKg,
        ProgressMetric.reps => topReps?.toDouble(),
        ProgressMetric.volume => volumeKg > 0 ? volumeKg : null,
        ProgressMetric.duration => longest == null ? null : longest!.inMilliseconds / 1000,
        ProgressMetric.distance => longestDistanceM,
      };

  /// The set behind [metric]'s value, for "100 kg × 5" captions.
  WorkoutSet? setFor(ProgressMetric metric, {bool level = false}) => switch (metric) {
        ProgressMetric.e1rm => e1rmSet,
        ProgressMetric.weight => level ? topLevelSet : topSet,
        ProgressMetric.reps => topRepsSet,
        ProgressMetric.volume => null,
        ProgressMetric.duration => longestSet,
        ProgressMetric.distance => longestDistanceSet,
      };
}

/// Everything about one exercise across all its machines.
class ExerciseProgress {
  const ExerciseProgress({required this.exerciseId, required this.sessions});

  final String exerciseId;

  /// Oldest first.
  final List<ScopeSession> sessions;

  bool get isEmpty => sessions.isEmpty;

  /// The tracking type of the latest workout.
  TrackingType? get trackingType => sessions.isEmpty ? null : sessions.last.trackingType;

  /// Machines used, most recent first: (id, name). A null id is "no machine".
  List<(String?, String?)> get machines {
    final seen = <String?>{};
    final out = <(String?, String?)>[];
    for (final s in sessions.reversed) {
      if (seen.add(s.equipmentId)) out.add((s.equipmentId, s.equipmentName));
    }
    return out;
  }

  List<ScopeSession> forMachine(String? equipmentId) =>
      [for (final s in sessions) if (s.equipmentId == equipmentId) s];
}

// -----------------------------------------------------------------------------------------------
// Overview

/// One finished workout's totals. Warm-ups are not counted.
class SessionStat {
  const SessionStat({
    required this.id,
    required this.startedAt,
    required this.utcOffsetMinutes,
    required this.endedAt,
    required this.sets,
    required this.reps,
    required this.volumeKg,
  });

  final String id;
  final DateTime startedAt;
  final int utcOffsetMinutes;
  final DateTime? endedAt;
  final int sets;
  final int reps;
  final double volumeKg;

  DateTime get localStart => startedAt.toUtc().add(Duration(minutes: utcOffsetMinutes));

  Duration? get duration => endedAt?.difference(startedAt);
}

class PeriodTotals {
  const PeriodTotals({
    required this.workouts,
    required this.sets,
    required this.reps,
    required this.volumeKg,
    required this.totalDuration,
    this.averageDuration,
    this.perWeek,
  });

  static const empty = PeriodTotals(workouts: 0, sets: 0, reps: 0, volumeKg: 0, totalDuration: Duration.zero);

  final int workouts;
  final int sets;
  final int reps;
  final double volumeKg;
  final Duration totalDuration;
  final Duration? averageDuration;

  /// Workouts per week, for periods of a week or longer.
  final double? perWeek;
}

/// Totals over [stats]. [days] is the period's length, used for workouts per week.
PeriodTotals summarize(List<SessionStat> stats, {int? days}) {
  var sets = 0, reps = 0, timed = 0;
  var volume = 0.0;
  var total = Duration.zero;
  for (final s in stats) {
    sets += s.sets;
    reps += s.reps;
    volume += s.volumeKg;
    final d = s.duration;
    if (d != null && d > Duration.zero) {
      total += d;
      timed++;
    }
  }
  return PeriodTotals(
    workouts: stats.length,
    sets: sets,
    reps: reps,
    volumeKg: volume,
    totalDuration: total,
    averageDuration: timed == 0 ? null : Duration(milliseconds: total.inMilliseconds ~/ timed),
    perWeek: days == null || days < 7 ? null : stats.length / (days / 7),
  );
}

/// One bar of a period chart.
class Bucket {
  const Bucket({required this.start, required this.workouts, required this.sets, required this.volumeKg});

  final DateTime start;
  final int workouts;
  final int sets;
  final double volumeKg;
}

/// Buckets from [from] up to (not including) [to], empty ones included so gaps show as gaps.
List<Bucket> bucketize(List<SessionStat> stats, Period period, BucketSize size, {required DateTime from, required DateTime to}) {
  final counts = <DateTime, (int, int, double)>{};
  for (final s in stats) {
    final b = period.bucketStart(s.localStart, size);
    final c = counts[b] ?? (0, 0, 0.0);
    counts[b] = (c.$1 + 1, c.$2 + s.sets, c.$3 + s.volumeKg);
  }
  final out = <Bucket>[];
  for (var b = period.bucketStart(from, size); b.isBefore(to); b = Period.nextBucket(b, size)) {
    final c = counts[b] ?? (0, 0, 0.0);
    out.add(Bucket(start: b, workouts: c.$1, sets: c.$2, volumeKg: c.$3));
  }
  return out;
}

/// How regularly you trained: workouts in each of the last [weeks] weeks, and the streak of
/// consecutive weeks with at least one workout.
class Consistency {
  const Consistency({required this.weeks, required this.streak});

  /// Oldest first; the last one is the week containing the period's end.
  final List<Bucket> weeks;

  /// Consecutive trained weeks ending with the last one. A week still in progress with no
  /// workout yet doesn't break the streak.
  final int streak;

  int get trainedWeeks => weeks.where((w) => w.workouts > 0).length;
}

Consistency consistency(
  List<SessionStat> stats, {
  required DateTime lastDay,
  required DateTime today,
  int weekStart = DateTime.monday,
  int weeks = 12,
}) {
  final p = Period.containing(PeriodKind.week, lastDay, weekStart: weekStart);
  final end = p.end!;
  final from = end.subtract(Duration(days: 7 * weeks));
  final buckets = bucketize(stats, p, BucketSize.week, from: from, to: end);
  var streak = 0;
  for (var i = buckets.length - 1; i >= 0; i--) {
    final inProgress = i == buckets.length - 1 && !wallDay(today).isBefore(buckets[i].start) && wallDay(today).isBefore(end);
    if (buckets[i].workouts > 0) {
      streak++;
    } else if (!inProgress) {
      break;
    }
  }
  return Consistency(weeks: buckets, streak: streak);
}

/// Sets per muscle. A set counts fully for each primary muscle and half for each secondary one.
class MuscleShare {
  const MuscleShare({required this.muscleId, required this.region, required this.sets});

  final String muscleId;

  /// `upper`, `lower` or `core`.
  final String region;
  final double sets;
}

class ExerciseCount {
  const ExerciseCount({required this.exerciseId, required this.name, required this.sets, required this.sessions});

  final String exerciseId;
  final String name;
  final int sets;
  final int sessions;
}

/// One workout's best e1RM for one exercise on one machine.
class E1rmSample {
  const E1rmSample({
    required this.exerciseId,
    required this.exerciseName,
    required this.equipmentId,
    required this.equipmentName,
    required this.localStart,
    required this.e1rmKg,
  });

  final String exerciseId;
  final String exerciseName;
  final String? equipmentId;
  final String? equipmentName;
  final DateTime localStart;
  final double e1rmKg;
}

/// Change in best e1RM from the first to the last workout of a period, on one machine.
class Improvement {
  const Improvement({required this.first, required this.last, required this.sessions});

  final E1rmSample first;
  final E1rmSample last;
  final int sessions;

  double get ratio => (last.e1rmKg - first.e1rmKg) / first.e1rmKg;
}

/// Exercises whose e1RM rose most over the period, as a share of where they started. Needs at
/// least two workouts on the same machine; exercises that went down are left out.
List<Improvement> mostImproved(List<E1rmSample> samples, {int limit = 3}) {
  final byScope = <(String, String?), List<E1rmSample>>{};
  for (final s in samples) {
    byScope.putIfAbsent((s.exerciseId, s.equipmentId), () => []).add(s);
  }
  final out = <Improvement>[];
  for (final list in byScope.values) {
    if (list.length < 2) continue;
    list.sort((a, b) => a.localStart.compareTo(b.localStart));
    final imp = Improvement(first: list.first, last: list.last, sessions: list.length);
    if (imp.ratio >= 0.005) out.add(imp); // under 0.5% is noise, not improvement
  }
  out.sort((a, b) => b.ratio.compareTo(a.ratio));
  return out.take(limit).toList();
}

/// An exercise with finished history, for the Progress tab's exercise list.
class TrainedExercise {
  const TrainedExercise({
    required this.exerciseId,
    required this.name,
    required this.trackingType,
    required this.lastStartedAt,
    required this.lastUtcOffsetMinutes,
    required this.sessions,
  });

  final String exerciseId;
  final String name;
  final TrackingType trackingType;
  final DateTime lastStartedAt;
  final int lastUtcOffsetMinutes;
  final int sessions;

  DateTime get lastLocal => lastStartedAt.toUtc().add(Duration(minutes: lastUtcOffsetMinutes));
}

/// "Nice" upper bound for axis scaling: 1, 2, 2.5 or 5 × 10^n at or above [v].
double niceCeil(double v) {
  if (v <= 0) return 1;
  final exp = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
  for (final m in const [1, 2, 2.5, 5, 10]) {
    if (m * exp >= v - 1e-9) return m * exp;
  }
  return 10 * exp;
}

// -----------------------------------------------------------------------------------------------
// Repository

/// Read-only analytics over finished, non-deleted workouts. Bounds are local wall-clock times
/// (see [Period]); `from` is inclusive and `to` exclusive, and null means unbounded.
abstract interface class AnalyticsRepository {
  /// Emits a new value whenever finished-workout data changes (not on edits to the workout in
  /// progress), so derived numbers are recomputed only when they can have changed.
  Stream<String> watchVersion();

  Future<DateTime?> firstWorkoutLocal();

  Future<List<SessionStat>> sessionStats({DateTime? from, DateTime? to});

  Future<List<MuscleShare>> muscleSets({DateTime? from, DateTime? to});

  Future<List<ExerciseCount>> exerciseCounts({DateTime? from, DateTime? to, int limit = 5});

  Future<List<E1rmSample>> e1rmSamples(E1rmFormula formula, {DateTime? from, DateTime? to});

  /// Exercise-on-machine workouts with their completed work sets (no warm-ups), oldest first.
  ///
  /// With [exerciseId] only that exercise; with [matchEquipment] also only [equipmentId] (null
  /// meaning "no machine"). [before] and [excludeSessionId] limit history to what came before a
  /// workout, for flagging records as they are logged.
  /// [fromLocal] and [toLocal] limit it to workouts that started in that local window.
  Future<List<ScopeSession>> scopeSessions({
    String? exerciseId,
    String? equipmentId,
    bool matchEquipment = false,
    DateTime? before,
    String? excludeSessionId,
    DateTime? fromLocal,
    DateTime? toLocal,
  });

  /// Each scope's bests from the workouts the same filters select (and, with [beforeLocal], that
  /// started before that local time), as SQL aggregates: no set rows leave the database.
  /// [exerciseIds] limits it to those exercises.
  Future<Map<(String, String?), PriorBests>> priorBests(
    E1rmFormula formula, {
    String? exerciseId,
    String? equipmentId,
    bool matchEquipment = false,
    DateTime? before,
    String? excludeSessionId,
    DateTime? beforeLocal,
    Set<String>? exerciseIds,
  });

  Future<List<TrainedExercise>> trainedExercises();
}
