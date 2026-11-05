import '../../../core/units/load.dart';
import '../../exercises/domain/tracking_type.dart';

enum SessionStatus { active, finished }

enum SetType {
  warmup('warmup'),
  working('working'),
  drop('drop'),
  failure('failure'),
  backoff('backoff');

  const SetType(this.dbValue);

  final String dbValue;

  static SetType fromDb(String v) => values.firstWhere((t) => t.dbValue == v);

  /// Warm-ups don't count toward volume, records or "best set".
  bool get countsAsWork => this != warmup;
}

class WorkoutSet {
  const WorkoutSet({
    required this.id,
    required this.sessionExerciseId,
    required this.sortKey,
    required this.setType,
    this.load,
    this.reps,
    this.duration,
    this.distanceM,
    this.rpe,
    this.rir,
    this.completedAt,
    this.notes,
  });

  final String id;
  final String sessionExerciseId;
  final String sortKey;
  final SetType setType;
  final Load? load;
  final int? reps;
  final Duration? duration;
  final double? distanceM;
  final double? rpe;
  final int? rir;

  /// Null means planned, not done yet.
  final DateTime? completedAt;
  final String? notes;

  bool get completed => completedAt != null;

  bool get hasValues => load != null || reps != null || duration != null || distanceM != null;
}

class SessionExercise {
  const SessionExercise({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.equipmentId,
    required this.sortKey,
    required this.exerciseName,
    required this.equipmentName,
    required this.trackingType,
    required this.sets,
    this.supersetKey,
    this.restSeconds,
    this.notes,
  });

  final String id;
  final String sessionId;
  final String exerciseId;
  final String? equipmentId;
  final String sortKey;

  /// Snapshots taken when the exercise was added (D5).
  final String exerciseName;
  final String? equipmentName;
  final TrackingType trackingType;
  final List<WorkoutSet> sets;
  final String? supersetKey;
  final int? restSeconds;
  final String? notes;

  int get completedSets => sets.where((s) => s.completed).length;
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.status,
    required this.startedAt,
    required this.utcOffsetMinutes,
    required this.exercises,
    this.title,
    this.endedAt,
    this.gymId,
    this.notes,
    this.restTimerEndsAt,
    this.restTimerTotal,
    this.deletedAt,
  });

  final String id;
  final String? title;
  final SessionStatus status;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int utcOffsetMinutes;
  final String? gymId;
  final String? notes;
  final DateTime? restTimerEndsAt;
  final Duration? restTimerTotal;
  final DateTime? deletedAt;
  final List<SessionExercise> exercises;

  bool get isActive => status == SessionStatus.active;

  int get completedSets => exercises.fold(0, (n, e) => n + e.completedSets);
}

/// One row of the history list.
class SessionSummary {
  const SessionSummary({
    required this.id,
    required this.title,
    required this.startedAt,
    required this.endedAt,
    required this.utcOffsetMinutes,
    required this.exerciseNames,
    required this.completedSets,
    required this.volumeKg,
    this.categoryIds = const [],
    this.deletedAt,
  });

  final String id;
  final String? title;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int utcOffsetMinutes;
  final List<String> exerciseNames;
  final int completedSets;

  /// Sum of load_kg × reps over completed non-warm-up sets of weight × reps and weighted bodyweight
  /// exercises (assistance isn't work). `level` loads are excluded.
  final double volumeKg;

  /// Categories trained, most sets first. Used to title untitled workouts.
  final List<String> categoryIds;
  final DateTime? deletedAt;

  Duration? get duration => endedAt?.difference(startedAt);
}

/// Last time's sets for an exercise on a machine (DATABASE.md, "Previous performance").
class PreviousPerformance {
  const PreviousPerformance({
    required this.sessionId,
    required this.startedAt,
    required this.equipmentId,
    required this.equipmentName,
    required this.sameEquipment,
    required this.sets,
  });

  final String sessionId;
  final DateTime startedAt;
  final String? equipmentId;
  final String? equipmentName;

  /// False when this is the fallback: the same exercise on other equipment.
  final bool sameEquipment;

  /// Completed sets, in order.
  final List<WorkoutSet> sets;

  /// Last time's set matching today's set at [index] in [today], aligned by set type: today's
  /// second working set is compared with last time's second working set.
  WorkoutSet? counterpart(List<WorkoutSet> today, int index) {
    final type = today[index].setType;
    final ordinal = today.take(index).where((s) => s.setType == type).length;
    final same = sets.where((s) => s.setType == type).toList();
    return ordinal < same.length ? same[ordinal] : null;
  }
}

/// Partial update of a set. Null fields are left unchanged; use the `clear*` flags to set NULL.
class SetPatch {
  const SetPatch({
    this.setType,
    this.load,
    this.clearLoad = false,
    this.reps,
    this.clearReps = false,
    this.duration,
    this.clearDuration = false,
    this.distanceM,
    this.clearDistance = false,
    this.rpe,
    this.clearRpe = false,
    this.rir,
    this.clearRir = false,
    this.notes,
    this.clearNotes = false,
  });

  final SetType? setType;
  final Load? load;
  final bool clearLoad;
  final int? reps;
  final bool clearReps;
  final Duration? duration;
  final bool clearDuration;
  final double? distanceM;
  final bool clearDistance;
  final double? rpe;
  final bool clearRpe;
  final int? rir;
  final bool clearRir;
  final String? notes;
  final bool clearNotes;
}

/// Thrown when starting a workout while another is in progress (D12).
class ActiveSessionExists implements Exception {
  const ActiveSessionExists(this.sessionId);

  final String sessionId;

  @override
  String toString() => 'A workout is already in progress ($sessionId)';
}
