import '../../progress/domain/analytics.dart';
import '../../progress/domain/e1rm.dart';
import '../../progress/domain/records.dart';

/// The rules, in the order their insights are listed (see `insightOrder`).
enum InsightRule { records, plateau, volumeJump, sleepBelow, muscleGap, balance }

/// How an insight reads. There is no negative tone: insights report what the log shows and never
/// judge it (D23).
enum InsightTone { neutral, positive }

/// One finding of one rule about one subject, with the rows it was based on.
class Insight {
  const Insight({
    required this.key,
    required this.fingerprint,
    required this.rule,
    required this.tone,
    required this.evidence,
    this.exerciseId,
    this.exerciseName,
    this.equipmentId,
    this.equipmentName,
    this.muscleId,
    this.muscleName,
  });

  /// Rule + subject, stable while the subject is the same: `plateau:<exercise>:<equipment or ->`.
  /// Dismissals are stored under it.
  final String key;

  /// Describes the evidence the finding rests on. A dismissed insight stays hidden while this is
  /// unchanged, and comes back when it changes (D23).
  final String fingerprint;
  final InsightRule rule;
  final InsightTone tone;
  final InsightEvidence evidence;

  /// The exercise the insight is about, when there is one: tapping it opens its progress.
  final String? exerciseId;
  final String? exerciseName;
  final String? equipmentId;
  final String? equipmentName;
  final String? muscleId;
  final String? muscleName;
}

/// What an insight was based on: the rows and the thresholds, so "Why am I seeing this?" can show
/// the real data and the rule in words.
sealed class InsightEvidence {
  const InsightEvidence();
}

/// One workout's best e1RM for one exercise on one machine, and the set that gave it.
class E1rmWorkout {
  const E1rmWorkout({
    required this.sessionId,
    required this.exerciseId,
    required this.exerciseName,
    required this.equipmentId,
    required this.equipmentName,
    required this.local,
    required this.e1rmKg,
    required this.loadKg,
    required this.reps,
  });

  final String sessionId;
  final String exerciseId;

  /// Current names, so a renamed exercise reads as it does everywhere else.
  final String exerciseName;
  final String? equipmentId;
  final String? equipmentName;

  /// Local wall-clock start, as a UTC date with the same fields (see `Period`).
  final DateTime local;
  final double e1rmKg;
  final double loadKg;
  final int reps;

  (String, String?) get scope => (exerciseId, equipmentId);
}

class PlateauEvidence extends InsightEvidence {
  const PlateauEvidence({
    required this.recent,
    required this.earlierBest,
    required this.earlierWorkouts,
    required this.formula,
    required this.recentWeeks,
    required this.baselineWeeks,
    required this.minRecentWorkouts,
    required this.minTotalWorkouts,
  });

  /// Each workout in the last [recentWeeks] weeks with its best e1RM, oldest first.
  final List<E1rmWorkout> recent;

  /// The best workout of the [baselineWeeks] weeks before.
  final E1rmWorkout earlierBest;
  final int earlierWorkouts;
  final E1rmFormula formula;
  final int recentWeeks;
  final int baselineWeeks;
  final int minRecentWorkouts;
  final int minTotalWorkouts;

  E1rmWorkout get recentBest => recent.reduce((a, b) => b.e1rmKg > a.e1rmKg ? b : a);
}

class RecordsEvidence extends InsightEvidence {
  const RecordsEvidence({required this.records, required this.since});

  /// What each workout broke this week, newest first (the overview's record detection, D13).
  final List<SessionRecords> records;

  /// The first day of this week.
  final DateTime since;

  /// One per record kind broken per workout, as the overview lists them.
  int get count => records.fold(0, (n, r) => n + r.kinds.length);
}

/// Sets for one muscle in one 7-day week.
class WeekSets {
  const WeekSets({required this.start, required this.sets});

  /// The week's first day (local wall-clock date).
  final DateTime start;
  final double sets;
}

class MuscleGapEvidence extends InsightEvidence {
  const MuscleGapEvidence({
    required this.weeks,
    required this.lastTrained,
    required this.recentWorkouts,
    required this.recentDays,
    required this.baselineWeeks,
    required this.minTrainedWeeks,
    required this.minRecentWorkouts,
  });

  /// The [baselineWeeks] weeks before the last [recentDays] days, then the recent weeks: oldest
  /// first. Weeks are 7-day spans ending today.
  final List<WeekSets> weeks;
  final DateTime lastTrained;

  /// Workouts (any muscle) in the last [recentDays] days.
  final int recentWorkouts;
  final int recentDays;
  final int baselineWeeks;
  final int minTrainedWeeks;
  final int minRecentWorkouts;

  int get trainedWeeks => weeks.take(baselineWeeks).where((w) => w.sets > 0).length;
}

/// A muscle's sets over the balance window.
class MuscleSets {
  const MuscleSets({required this.muscleId, required this.name, required this.sets});

  final String muscleId;
  final String name;
  final double sets;
}

enum BalanceSide { push, pull }

class BalanceEvidence extends InsightEvidence {
  const BalanceEvidence({
    required this.push,
    required this.pull,
    required this.days,
    required this.minRatio,
    required this.minSets,
  });

  /// Every push and pull muscle in the taxonomy, with its sets (zero included).
  final List<MuscleSets> push;
  final List<MuscleSets> pull;
  final int days;
  final double minRatio;
  final int minSets;

  double get pushSets => push.fold(0.0, (n, m) => n + m.sets);
  double get pullSets => pull.fold(0.0, (n, m) => n + m.sets);
  BalanceSide get larger => pushSets >= pullSets ? BalanceSide.push : BalanceSide.pull;

  /// Larger side ÷ smaller side; infinite when the smaller side has no sets.
  double get ratio {
    final hi = pushSets >= pullSets ? pushSets : pullSets;
    final lo = pushSets >= pullSets ? pullSets : pushSets;
    return lo == 0 ? double.infinity : hi / lo;
  }
}

/// Volume and workouts in one 7-day week.
class WeekVolume {
  const WeekVolume({required this.start, required this.volumeKg, required this.workouts});

  final DateTime start;
  final double volumeKg;
  final int workouts;
}

class VolumeJumpEvidence extends InsightEvidence {
  const VolumeJumpEvidence({
    required this.weeks,
    required this.minIncrease,
    required this.minTrainedWeeks,
  });

  /// The baseline weeks, oldest first, then the last 7 days.
  final List<WeekVolume> weeks;

  /// 0.5 = 50% above the average.
  final double minIncrease;
  final int minTrainedWeeks;

  int get baselineWeeks => weeks.length - 1;
  WeekVolume get last => weeks.last;
  double get average => weeks.take(baselineWeeks).fold(0.0, (n, w) => n + w.volumeKg) / baselineWeeks;
  int get trainedWeeks => weeks.take(baselineWeeks).where((w) => w.workouts > 0).length;

  /// How far the last 7 days are above the average: 0.62 = 62% more.
  double get increase => last.volumeKg / average - 1;
}

/// One night's sleep from a check-in.
class SleepNight {
  const SleepNight({required this.day, required this.minutes});

  /// Check-in day key, `YYYY-MM-DD`.
  final String day;
  final int minutes;
}

class SleepEvidence extends InsightEvidence {
  const SleepEvidence({
    required this.recent,
    required this.baseline,
    required this.recentDays,
    required this.baselineDays,
    required this.minRecentNights,
    required this.minBaselineNights,
    required this.minDrop,
  });

  /// Nights in the last [recentDays] days and in the [baselineDays] days before, oldest first.
  final List<SleepNight> recent;
  final List<SleepNight> baseline;
  final int recentDays;
  final int baselineDays;
  final int minRecentNights;
  final int minBaselineNights;
  final Duration minDrop;

  static double _avg(List<SleepNight> n) => n.fold(0, (s, x) => s + x.minutes) / n.length;

  /// Average minutes.
  double get recentAverage => _avg(recent);
  double get baselineAverage => _avg(baseline);
  double get drop => baselineAverage - recentAverage;
}

/// A muscle in the bundled taxonomy.
class MuscleInfo {
  const MuscleInfo({required this.id, required this.name});

  final String id;
  final String name;
}

/// Sets for one muscle in one 7-day week, counted as in the overview's muscle distribution
/// (primary muscles count a set fully, secondary ones half).
class MuscleWeekRow {
  const MuscleWeekRow({required this.muscleId, required this.weeksAgo, required this.sets, required this.lastLocal});

  final String muscleId;

  /// 0 = the last 7 days (today included), 1 = the 7 days before, …
  final int weeksAgo;
  final double sets;

  /// The latest workout in that week that trained the muscle.
  final DateTime lastLocal;
}

/// Everything the rules look at, loaded by bounded SQL windows ending today. Rules never query.
class InsightSnapshot {
  const InsightSnapshot({
    required this.today,
    required this.formula,
    this.weekStart = DateTime.monday,
    this.e1rm = const [],
    this.weekSessions = const [],
    this.weekPrior = const {},
    this.workouts = const [],
    this.muscleWeeks = const [],
    this.muscles = const [],
    this.sleep = const [],
  });

  /// Today's local date (midnight, as a UTC date with the same fields).
  final DateTime today;
  final E1rmFormula formula;

  /// [DateTime.weekday] the week starts on, for "this week".
  final int weekStart;

  /// Best e1RM per workout per (exercise, machine), weight × reps only, mass loads only, over the
  /// plateau rule's whole window.
  final List<E1rmWorkout> e1rm;

  /// This week's exercise-on-machine workouts and their bests from before the week (D13).
  final List<ScopeSession> weekSessions;
  final Map<(String, String?), PriorBests> weekPrior;

  /// Finished workouts over the volume rule's window, with volume.
  final List<SessionStat> workouts;

  /// Sets per muscle per week over the muscle-gap window.
  final List<MuscleWeekRow> muscleWeeks;

  /// The taxonomy in its order.
  final List<MuscleInfo> muscles;

  /// Nights with sleep logged over the sleep rule's window, oldest first.
  final List<SleepNight> sleep;

  /// The day after today: windows end here (exclusive).
  DateTime get end => today.add(const Duration(days: 1));
}

abstract interface class InsightsRepository {
  /// Loads what the rules need for [today] (a local date). Each query covers a window ending
  /// today, so the cost follows the windows, not the length of the history.
  Future<InsightSnapshot> loadSnapshot({required DateTime today, required E1rmFormula formula});

  /// Changes whenever a check-in is saved or deleted.
  Stream<String> watchCheckinsVersion();

  /// Dismissed insight key → the fingerprint it was dismissed with.
  Stream<Map<String, String>> watchDismissals();

  /// Hides [insight] until its fingerprint changes.
  Future<void> dismiss(Insight insight);

  /// Shows a dismissed insight again.
  Future<void> restore(String key);
}
