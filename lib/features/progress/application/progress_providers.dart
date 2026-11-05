import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/time/clock.dart';
import '../../workout/application/workout_providers.dart' show PreviousKey;
import '../../workout/domain/workout.dart';
import '../domain/analytics.dart';
import '../domain/e1rm.dart';
import '../domain/period.dart';
import '../domain/records.dart';

/// Changes only when finished-workout data changes. Every analytics provider waits on it, so
/// ticking sets in the workout in progress doesn't recompute five years of statistics.
final analyticsVersionProvider =
    StreamProvider<String>((ref) => ref.watch(analyticsRepositoryProvider).watchVersion());

final e1rmFormulaProvider =
    Provider<E1rmFormula>((ref) => ref.watch(settingsProvider).value?.e1rmFormula ?? E1rmFormula.epley);

// -----------------------------------------------------------------------------------------------
// Records

/// For the overview: records set between [from] and [to] (local), newest first. Each scope starts
/// from its bests before [from] (one SQL aggregate) and only the window's sets are read, so the
/// cost follows the window, not the length of the history.
Future<List<SessionRecords>> recordsInWindow(Ref ref, {required DateTime from, DateTime? to}) async {
  final repo = ref.read(analyticsRepositoryProvider);
  final formula = ref.read(e1rmFormulaProvider);
  final sessions = await repo.scopeSessions(fromLocal: from, toLocal: to);
  final prior = await repo.priorBests(formula, beforeLocal: from, exerciseIds: {for (final s in sessions) s.exerciseId});
  return recordHistory(sessions, formula: formula, prior: prior);
}

/// One exercise on one machine's bests from workouts before [PreviousKey.before] (or all finished
/// ones), so the ledger can flag a record the moment a set is ticked.
final priorBestsProvider = FutureProvider.autoDispose.family<PriorBests, PreviousKey>((ref, key) async {
  await ref.watch(analyticsVersionProvider.future);
  final formula = ref.watch(e1rmFormulaProvider);
  final bests = await ref.watch(analyticsRepositoryProvider).priorBests(
        formula,
        exerciseId: key.exerciseId,
        equipmentId: key.equipmentId,
        matchEquipment: true,
        before: key.before,
        excludeSessionId: key.sessionId,
      );
  return bests[(key.exerciseId, key.equipmentId)] ?? PriorBests.none;
});

// -----------------------------------------------------------------------------------------------
// One exercise

final exerciseProgressProvider = FutureProvider.autoDispose.family<ExerciseProgress, String>((ref, exerciseId) async {
  await ref.watch(analyticsVersionProvider.future);
  final sessions = await ref.watch(analyticsRepositoryProvider).scopeSessions(exerciseId: exerciseId);
  return ExerciseProgress(exerciseId: exerciseId, sessions: sessions);
});

final trainedExercisesProvider = FutureProvider<List<TrainedExercise>>((ref) async {
  await ref.watch(analyticsVersionProvider.future);
  return ref.watch(analyticsRepositoryProvider).trainedExercises();
});

// -----------------------------------------------------------------------------------------------
// Overview

/// The period the Progress overview shows. Starts on the current month.
class ProgressPeriodController extends Notifier<Period> {
  @override
  Period build() => Period.containing(PeriodKind.month, ref.read(clockProvider).now());

  void select(Period p) => state = p;
}

final progressPeriodProvider = NotifierProvider<ProgressPeriodController, Period>(ProgressPeriodController.new);

class OverviewData {
  const OverviewData({
    required this.period,
    required this.sessions,
    required this.totals,
    required this.previousTotals,
    this.previousPeriod,
    required this.bucketSize,
    required this.buckets,
    required this.consistency,
    required this.muscles,
    required this.mostTrained,
    required this.mostImproved,
    required this.records,
    this.recordsSince,
    required this.hasHistory,
  });

  final Period period;
  final List<SessionStat> sessions;
  final PeriodTotals totals;

  /// The period before, for comparison. Null for all time.
  final PeriodTotals? previousTotals;

  /// What [previousTotals] covers: the previous period, or its first days when this one is still
  /// in progress.
  final Period? previousPeriod;
  final BucketSize? bucketSize;
  final List<Bucket> buckets;
  final Consistency consistency;
  final List<MuscleShare> muscles;
  final List<ExerciseCount> mostTrained;
  final List<Improvement> mostImproved;

  /// Records set in this period, newest first.
  final List<SessionRecords> records;

  /// For all time: records are those since this day (the last 90 days).
  final DateTime? recordsSince;

  /// False when nothing at all has been logged yet (first-run state).
  final bool hasHistory;
}

final overviewProvider = FutureProvider.autoDispose.family<OverviewData, Period>((ref, period) async {
  await ref.watch(analyticsVersionProvider.future);
  final repo = ref.watch(analyticsRepositoryProvider);
  final formula = ref.watch(e1rmFormulaProvider);
  final today = wallDay(ref.watch(clockProvider).now());
  // All time would mean replaying every set ever logged; it shows the last 90 days instead.
  final recordsFrom = period.start ?? today.subtract(const Duration(days: 90));
  final records = await recordsInWindow(ref, from: recordsFrom, to: period.end);

  final first = await repo.firstWorkoutLocal();
  final stats = await repo.sessionStats(from: period.start, to: period.end);
  // A period still in progress is compared with the same number of days at the start of the one
  // before (1–5 Nov with 1–5 Oct), not with all of it, and its per-week rate uses days so far.
  final inProgress = period.start != null && period.contains(today);
  final elapsed = inProgress ? today.difference(period.start!).inDays + 1 : period.days;
  final full = period.previous;
  final prev = full == null || !inProgress
      ? full
      : Period.custom(
          full.start!,
          full.start!.add(Duration(days: elapsed! - 1)).isBefore(full.end!)
              ? full.start!.add(Duration(days: elapsed - 1))
              : full.lastDay!,
          weekStart: period.weekStart,
        );
  final prevStats = prev == null ? null : await repo.sessionStats(from: prev.start, to: prev.end);

  final size = period.bucketSizeFor(firstWorkout: first, today: today);
  final bucketFrom = period.start ?? (first == null ? today : wallDay(first));
  final bucketTo = period.end ?? today.add(const Duration(days: 1));
  final buckets = size == null ? const <Bucket>[] : bucketize(stats, period, size, from: bucketFrom, to: bucketTo);

  final lastDay = period.lastDay == null || period.lastDay!.isAfter(today) ? today : period.lastDay!;
  final weekEnd = Period.containing(PeriodKind.week, lastDay, weekStart: period.weekStart).end!;
  final trailing = await repo.sessionStats(from: weekEnd.subtract(const Duration(days: 7 * 12)), to: weekEnd);

  final days = elapsed ?? (first == null ? null : today.difference(wallDay(first)).inDays + 1);
  return OverviewData(
    period: period,
    sessions: stats,
    totals: summarize(stats, days: days),
    previousTotals: prevStats == null ? null : summarize(prevStats, days: prev!.days),
    previousPeriod: prev,
    bucketSize: size,
    buckets: buckets,
    consistency: consistency(trailing, lastDay: lastDay, today: today, weekStart: period.weekStart),
    muscles: await repo.muscleSets(from: period.start, to: period.end),
    mostTrained: await repo.exerciseCounts(from: period.start, to: period.end),
    mostImproved: mostImproved(await repo.e1rmSamples(formula, from: period.start, to: period.end)),
    records: records,
    recordsSince: period.start == null ? recordsFrom : null,
    hasHistory: first != null,
  );
});

// -----------------------------------------------------------------------------------------------
// Records in a workout

/// What [entry]'s ticked sets broke, against its exercise-on-machine history before [session]
/// (D4). Recomputed on every rebuild from the live session, so a record shows the moment a set
/// is ticked, and disappears again if it is unticked or edited down. Null while history loads.
SessionRecords? entryRecords(WidgetRef ref, WorkoutSession session, SessionExercise entry) {
  final prior = ref
      .watch(priorBestsProvider(PreviousKey(
        exerciseId: entry.exerciseId,
        equipmentId: entry.equipmentId,
        sessionId: session.id,
        before: session.isActive ? null : session.startedAt,
      )))
      .value;
  if (prior == null) return null;
  final today = ScopeSession(
    sessionId: session.id,
    startedAt: session.startedAt,
    utcOffsetMinutes: session.utcOffsetMinutes,
    exerciseId: entry.exerciseId,
    exerciseName: entry.exerciseName,
    equipmentId: entry.equipmentId,
    equipmentName: entry.equipmentName,
    trackingType: entry.trackingType,
    sets: [for (final s in entry.sets) if (s.completed) s],
  );
  return RecordTracker.seeded(prior, formula: ref.watch(e1rmFormulaProvider)).add(today);
}
