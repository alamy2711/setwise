import '../../../core/units/load.dart';
import '../../exercises/domain/tracking_type.dart';
import '../../workout/domain/workout.dart';
import 'e1rm.dart';

/// The kinds of personal record. Which apply depends on the tracking type ([recordKindsFor]).
enum RecordKind {
  /// Heaviest load lifted in a set.
  heaviest,

  /// Best estimated one-rep max.
  e1rm,

  /// More reps than ever at this load or heavier. Not counted on a set that is also [heaviest].
  repsAtLoad,

  /// Most reps in one set, for exercises without an external load.
  mostReps,

  /// Most load × reps in one workout.
  sessionVolume,

  longestDuration,
  longestDistance,
}

Set<RecordKind> recordKindsFor(TrackingType t) => switch (t) {
      TrackingType.weightReps => const {RecordKind.heaviest, RecordKind.e1rm, RecordKind.repsAtLoad, RecordKind.sessionVolume},
      TrackingType.weightedBodyweight => const {RecordKind.heaviest, RecordKind.repsAtLoad, RecordKind.sessionVolume},
      TrackingType.bodyweightReps || TrackingType.repsOnly || TrackingType.assistedBodyweight => const {RecordKind.mostReps},
      TrackingType.duration => const {RecordKind.longestDuration},
      TrackingType.weightDuration => const {RecordKind.heaviest, RecordKind.longestDuration},
      TrackingType.distanceDuration => const {RecordKind.longestDistance},
    };

/// Volume counts the external load only. Assisted exercises are left out because their load is
/// help, not work; body weight isn't known, so weighted bodyweight counts the added load.
bool countsVolume(TrackingType t) => t == TrackingType.weightReps || t == TrackingType.weightedBodyweight;

/// e1RM is estimated only for plain weight × reps exercises.
bool countsE1rm(TrackingType t) => t == TrackingType.weightReps;

/// One exercise on one machine in one finished workout, with its completed sets in order.
/// The unit that progress and records are calculated over (D4).
class ScopeSession {
  const ScopeSession({
    required this.sessionId,
    required this.startedAt,
    required this.utcOffsetMinutes,
    required this.exerciseId,
    required this.exerciseName,
    required this.equipmentId,
    required this.equipmentName,
    required this.trackingType,
    required this.sets,
  });

  final String sessionId;
  final DateTime startedAt;
  final int utcOffsetMinutes;
  final String exerciseId;

  /// As logged (D5).
  final String exerciseName;
  final String? equipmentId;
  final String? equipmentName;
  final TrackingType trackingType;

  /// Completed sets in order. The repository loads work sets only; calculations skip warm-ups
  /// either way.
  final List<WorkoutSet> sets;

  /// Local wall-clock start (see `sessionLocalStart`).
  DateTime get localStart => startedAt.toUtc().add(Duration(minutes: utcOffsetMinutes));

  Iterable<WorkoutSet> get workSets => sets.where((s) => s.setType.countsAsWork);

  /// The (exercise, equipment) key records are scoped to.
  (String, String?) get scope => (exerciseId, equipmentId);
}

/// A current best, with where it was set.
class RecordEntry {
  const RecordEntry({
    required this.kind,
    required this.value,
    required this.session,
    this.set,
    this.isLevel = false,
  });

  final RecordKind kind;

  /// kg for loads, e1RM and volume (or the level number when [isLevel]); reps; seconds; metres.
  final double value;
  final ScopeSession session;

  /// The set, or null for [RecordKind.sessionVolume].
  final WorkoutSet? set;

  /// A machine's pin-position load: never compared with kilograms.
  final bool isLevel;
}

/// What one workout broke, per set.
class SessionRecords {
  const SessionRecords({required this.session, required this.bySet, required this.volume});

  final ScopeSession session;

  /// Set id → the records it set, in the order the sets were done.
  final Map<String, Set<RecordKind>> bySet;

  /// True when the workout's total volume was a record.
  final bool volume;

  /// The distinct kinds broken: a heavier single and a better e1RM on the same set are two.
  Set<RecordKind> get kinds => {for (final k in bySet.values) ...k, if (volume) RecordKind.sessionVolume};

  bool get isEmpty => bySet.isEmpty && !volume;
}

const _eps = 1e-6;

/// A scope's bests from before some point, as plain numbers: enough to tell whether a new set
/// beats them, without replaying (or even loading) every earlier set. Built from SQL aggregates
/// by [PriorBests.fromRows].
class PriorBests {
  const PriorBests({required this.values, required this.repMax, required this.sessions});

  static const none = PriorBests(values: {}, repMax: {}, sessions: 0);

  final Map<(RecordKind, bool), double> values;

  /// Per load family (true = level): reps → heaviest load for that many reps.
  final Map<bool, Map<int, double>> repMax;

  /// Earlier workouts in this scope; zero means the next one is the baseline.
  final int sessions;

  /// Applies the same rules as [RecordTracker.add] to per-(tracking type, reps, load family)
  /// maxima, so seeding from SQL and replaying every set agree (tested).
  factory PriorBests.fromRows(
    List<PriorRow> rows, {
    required double? bestVolumeKg,
    required int sessions,
    E1rmFormula formula = E1rmFormula.epley,
  }) {
    final values = <(RecordKind, bool), double>{};
    final repMax = <bool, Map<int, double>>{false: {}, true: {}};
    void up((RecordKind, bool) k, double v) {
      if (v > (values[k] ?? double.negativeInfinity)) values[k] = v;
    }

    for (final r in rows) {
      final kinds = recordKindsFor(r.trackingType);
      final reps = r.reps;
      final load = r.maxLoad;
      if (kinds.contains(RecordKind.heaviest) && load != null && load > 0 && (!r.trackingType.usesReps || (reps != null && reps > 0))) {
        up((RecordKind.heaviest, r.level), load);
      }
      if (kinds.contains(RecordKind.e1rm) && !r.level && load != null && reps != null) {
        final e = formula.estimate(load, reps);
        if (e != null) up((RecordKind.e1rm, false), e);
      }
      if (kinds.contains(RecordKind.repsAtLoad) && reps != null && reps > 0) {
        final x = load ?? (r.trackingType == TrackingType.weightedBodyweight && r.hasNoLoad ? 0.0 : null);
        if (x != null && x > (repMax[r.level]![reps] ?? double.negativeInfinity)) repMax[r.level]![reps] = x;
      }
      if (kinds.contains(RecordKind.mostReps) && reps != null && reps > 0) up((RecordKind.mostReps, false), reps.toDouble());
      if (kinds.contains(RecordKind.longestDuration) && r.maxDurationMs != null && r.maxDurationMs! > 0) {
        up((RecordKind.longestDuration, false), r.maxDurationMs! / 1000);
      }
      if (kinds.contains(RecordKind.longestDistance) && r.maxDistanceM != null && r.maxDistanceM! > 0) {
        up((RecordKind.longestDistance, false), r.maxDistanceM!);
      }
    }
    if (bestVolumeKg != null && bestVolumeKg > 0) values[(RecordKind.sessionVolume, false)] = bestVolumeKg;
    return PriorBests(values: values, repMax: repMax, sessions: sessions);
  }
}

/// Maxima of a scope's earlier work sets with one tracking type, rep count and load family.
class PriorRow {
  const PriorRow({
    required this.trackingType,
    required this.reps,
    required this.level,
    this.maxLoad,
    this.hasNoLoad = false,
    this.maxDurationMs,
    this.maxDistanceM,
  });

  final TrackingType trackingType;
  final int? reps;
  final bool level;

  /// kg, or the level number when [level].
  final double? maxLoad;

  /// Some set in the group had no load (weighted bodyweight with nothing added).
  final bool hasNoLoad;
  final int? maxDurationMs;
  final double? maxDistanceM;
}

/// Walks one scope's workouts in order and keeps the bests. Each [add] reports which sets beat
/// everything before them, including earlier sets of the same workout, so a record shows the
/// moment it is logged.
///
/// The first workout only sets the baseline: nothing in it is flagged, so a first session's
/// ramp-up sets aren't all called records.
class RecordTracker {
  RecordTracker({this.formula = E1rmFormula.epley});

  /// Starts from [prior] instead of replaying history. Such a tracker flags records exactly like
  /// a replayed one, but [best] and [repMaxes] only know about workouts added after seeding.
  RecordTracker.seeded(PriorBests prior, {this.formula = E1rmFormula.epley}) {
    _value.addAll(prior.values);
    for (final family in const [false, true]) {
      _repMax[family]!.addAll(prior.repMax[family] ?? const {});
    }
    _sessions = prior.sessions;
  }

  final E1rmFormula formula;

  final Map<(RecordKind, bool), double> _value = {};
  final Map<(RecordKind, bool), RecordEntry> _entry = {};

  /// Per load family (level or mass): reps → heaviest load lifted for that many reps.
  final Map<bool, Map<int, double>> _repMax = {false: {}, true: {}};

  /// Mass only: reps → the set that holds the best load at that rep count.
  final Map<int, RecordEntry> _repMaxSets = {};

  int _sessions = 0;

  int get sessions => _sessions;

  /// An independent copy, so a workout in progress can be checked against history without
  /// changing the history's bests.
  RecordTracker copy() => RecordTracker(formula: formula)
    .._value.addAll(_value)
    .._entry.addAll(_entry)
    .._repMax[false]!.addAll(_repMax[false]!)
    .._repMax[true]!.addAll(_repMax[true]!)
    .._repMaxSets.addAll(_repMaxSets)
    .._sessions = _sessions;

  /// Current bests with where they were set, one per kind (heaviest can have a mass and a level
  /// entry).
  List<RecordEntry> get records => _entry.values.toList();

  RecordEntry? best(RecordKind kind, {bool level = false}) => _entry[(kind, level)];

  /// The best value of [kind] so far, including seeded history.
  double? bestValue(RecordKind kind, {bool level = false}) => _value[(kind, level)];

  /// The heaviest mass load for each rep count from 1 to [E1rmFormula.maxReps], leaving out a
  /// count when a set with more reps was at least as heavy (87.5 × 10 makes 87.5 × 5 news to
  /// nobody).
  Map<int, RecordEntry> get repMaxes {
    final reps = _repMaxSets.keys.toList()..sort();
    return {
      for (final r in reps)
        if (r <= E1rmFormula.maxReps &&
            !reps.any((more) => more > r && _repMaxSets[more]!.value >= _repMaxSets[r]!.value - _eps))
          r: _repMaxSets[r]!,
    };
  }

  SessionRecords add(ScopeSession s) {
    final flag = _sessions > 0;
    _sessions++;
    final kinds = recordKindsFor(s.trackingType);
    final bySet = <String, Set<RecordKind>>{};

    bool beat(RecordKind kind, double value, WorkoutSet? set, {bool level = false}) {
      final current = _value[(kind, level)];
      if (current != null && value <= current + _eps) return false;
      _value[(kind, level)] = value;
      _entry[(kind, level)] = RecordEntry(kind: kind, value: value, session: s, set: set, isLevel: level);
      return flag;
    }

    var volume = 0.0;
    for (final set in s.workSets) {
      final hit = <RecordKind>{};
      final load = set.load;
      final level = load?.unit == LoadUnit.level;
      final reps = set.reps;
      final loadValue = load == null ? null : (level ? load.value : load.kg);

      if (kinds.contains(RecordKind.heaviest) && loadValue != null && loadValue > 0) {
        final needsReps = s.trackingType.usesReps;
        if (!needsReps || (reps != null && reps > 0)) {
          if (beat(RecordKind.heaviest, loadValue, set, level: level)) hit.add(RecordKind.heaviest);
        }
      }
      if (kinds.contains(RecordKind.e1rm) && !level && loadValue != null && reps != null) {
        final e = formula.estimate(loadValue, reps);
        if (e != null && beat(RecordKind.e1rm, e, set)) hit.add(RecordKind.e1rm);
      }
      if (kinds.contains(RecordKind.repsAtLoad) && reps != null && reps > 0) {
        // Weighted bodyweight with nothing added is a set at zero added load.
        final x = loadValue ?? (s.trackingType == TrackingType.weightedBodyweight ? 0.0 : null);
        if (x != null && _repsAtLoad(level, x, reps, s, set) && flag && !hit.contains(RecordKind.heaviest)) {
          hit.add(RecordKind.repsAtLoad);
        }
      }
      if (kinds.contains(RecordKind.mostReps) && reps != null && reps > 0) {
        if (beat(RecordKind.mostReps, reps.toDouble(), set)) hit.add(RecordKind.mostReps);
      }
      if (kinds.contains(RecordKind.longestDuration) && set.duration != null && set.duration! > Duration.zero) {
        if (beat(RecordKind.longestDuration, set.duration!.inMilliseconds / 1000, set)) hit.add(RecordKind.longestDuration);
      }
      if (kinds.contains(RecordKind.longestDistance) && set.distanceM != null && set.distanceM! > 0) {
        if (beat(RecordKind.longestDistance, set.distanceM!, set)) hit.add(RecordKind.longestDistance);
      }
      if (countsVolume(s.trackingType) && !level && loadValue != null && reps != null) {
        volume += loadValue * reps;
      }
      if (hit.isNotEmpty) bySet[set.id] = hit;
    }
    final volumeRecord = kinds.contains(RecordKind.sessionVolume) && volume > 0 && beat(RecordKind.sessionVolume, volume, null);
    return SessionRecords(session: s, bySet: bySet, volume: volumeRecord);
  }

  /// Records [reps] at load [x]. True when no earlier set did as many reps at [x] or heavier.
  bool _repsAtLoad(bool level, double x, int reps, ScopeSession s, WorkoutSet set) {
    final table = _repMax[level]!;
    var isRecord = true;
    for (final MapEntry(key: r, value: best) in table.entries) {
      if (r >= reps && best >= x - _eps) {
        isRecord = false;
        break;
      }
    }
    final current = table[reps];
    if (current == null || x > current + _eps) {
      table[reps] = x;
      if (!level) {
        _repMaxSets[reps] = RecordEntry(kind: RecordKind.repsAtLoad, value: x, session: s, set: set);
      }
    }
    return isRecord;
  }
}

/// Runs [sessions] (any scopes, any order) through one tracker per scope, oldest first, each
/// starting from its [prior] bests when given. Returns what each workout broke, newest first,
/// skipping workouts that broke nothing.
List<SessionRecords> recordHistory(
  Iterable<ScopeSession> sessions, {
  E1rmFormula formula = E1rmFormula.epley,
  Map<(String, String?), PriorBests> prior = const {},
}) {
  // Stable: workouts that start at the same moment keep their given order.
  final indexed = sessions.indexed.toList()
    ..sort((a, b) {
      final c = a.$2.startedAt.compareTo(b.$2.startedAt);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  final sorted = [for (final (_, s) in indexed) s];
  final trackers = <(String, String?), RecordTracker>{};
  final out = <SessionRecords>[];
  for (final s in sorted) {
    final tracker = trackers.putIfAbsent(
      s.scope,
      () => prior[s.scope] == null ? RecordTracker(formula: formula) : RecordTracker.seeded(prior[s.scope]!, formula: formula),
    );
    final r = tracker.add(s);
    if (!r.isEmpty) out.add(r);
  }
  return out.reversed.toList();
}
