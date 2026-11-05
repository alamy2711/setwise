import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';
import 'package:setwise/features/insights/domain/insight.dart';
import 'package:setwise/features/insights/domain/insight_rules.dart';
import 'package:setwise/features/progress/domain/analytics.dart';
import 'package:setwise/features/progress/domain/e1rm.dart';
import 'package:setwise/features/progress/domain/records.dart';
import 'package:setwise/features/workout/domain/workout.dart';

/// Wednesday 4 March 2026; the week started on Monday 2 March. Windows end on 5 March (exclusive).
final today = DateTime.utc(2026, 3, 4);

/// [daysAgo] days before today at 18:00, local wall-clock time.
DateTime at(int daysAgo, {int hour = 18}) => today.subtract(Duration(days: daysAgo)).add(Duration(hours: hour));

InsightSnapshot snap({
  List<E1rmWorkout> e1rm = const [],
  List<ScopeSession> weekSessions = const [],
  Map<(String, String?), PriorBests> weekPrior = const {},
  List<SessionStat> workouts = const [],
  List<MuscleWeekRow> muscleWeeks = const [],
  List<SleepNight> sleep = const [],
}) =>
    InsightSnapshot(
      today: today,
      formula: E1rmFormula.epley,
      e1rm: e1rm,
      weekSessions: weekSessions,
      weekPrior: weekPrior,
      workouts: workouts,
      muscleWeeks: muscleWeeks,
      muscles: const [
        MuscleInfo(id: 'chest', name: 'Chest'),
        MuscleInfo(id: 'shoulders', name: 'Shoulders'),
        MuscleInfo(id: 'triceps', name: 'Triceps'),
        MuscleInfo(id: 'lats', name: 'Lats'),
        MuscleInfo(id: 'biceps', name: 'Biceps'),
        MuscleInfo(id: 'hamstrings', name: 'Hamstrings'),
      ],
      sleep: sleep,
    );

E1rmWorkout ew(int daysAgo, double e1rm, {String exercise = 'bench', String? equipment, String? session}) => E1rmWorkout(
      sessionId: session ?? 's$daysAgo-$exercise-${equipment ?? '-'}',
      exerciseId: exercise,
      exerciseName: 'Bench press',
      equipmentId: equipment,
      equipmentName: equipment == null ? null : 'Machine $equipment',
      local: at(daysAgo),
      e1rmKg: e1rm,
      loadKg: e1rm / (1 + 5 / 30),
      reps: 5,
    );

SessionStat workout(int daysAgo, {double volumeKg = 1000}) => SessionStat(
      id: 'w$daysAgo',
      startedAt: at(daysAgo),
      utcOffsetMinutes: 0,
      endedAt: null,
      sets: 10,
      reps: 50,
      volumeKg: volumeKg,
    );

String day(int daysAgo) {
  final d = today.subtract(Duration(days: daysAgo));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

void main() {
  group('plateau', () {
    test('fires at the threshold: 4 recent workouts, 6 in all, recent best not above the earlier best', () {
      final rows = [ew(60, 100), ew(50, 98), ew(30, 99), ew(20, 100), ew(10, 97), ew(1, 99.5)];
      final out = plateauRule(snap(e1rm: rows));
      expect(out, hasLength(1));
      final i = out.single;
      expect(i.key, 'plateau:bench:-');
      expect(i.rule, InsightRule.plateau);
      expect(i.tone, InsightTone.neutral);
      expect(i.exerciseId, 'bench');
      final e = i.evidence as PlateauEvidence;
      expect(e.recent.map((w) => w.e1rmKg), [99, 100, 97, 99.5], reason: 'oldest first');
      expect(e.earlierBest.e1rmKg, 100);
      expect(e.earlierBest.local, at(60));
      expect(e.earlierWorkouts, 2);
      expect(e.recentBest.sessionId, 's20-bench--');
      expect(i.fingerprint, 's60-bench--|s20-bench--');
      expect((e.recentWeeks, e.baselineWeeks, e.minRecentWorkouts, e.minTotalWorkouts), (6, 12, 4, 6));
    });

    test('stays quiet just below each threshold', () {
      // 3 recent workouts (plus 3 earlier).
      expect(plateauRule(snap(e1rm: [ew(80, 100), ew(60, 100), ew(50, 100), ew(30, 99), ew(20, 99), ew(1, 99)])), isEmpty);
      // 4 recent, only 5 in all.
      expect(plateauRule(snap(e1rm: [ew(50, 100), ew(30, 99), ew(20, 99), ew(10, 99), ew(1, 99)])), isEmpty);
      // 6 recent and nothing earlier to compare with.
      expect(plateauRule(snap(e1rm: [for (final d in [1, 5, 10, 15, 20, 30]) ew(d, 99)])), isEmpty);
      // The recent best is above the earlier best.
      expect(plateauRule(snap(e1rm: [ew(60, 100), ew(50, 100), ew(30, 99), ew(20, 100.5), ew(10, 99), ew(1, 99)])), isEmpty);
    });

    test('the 6-week boundary: 41 days ago is recent, 42 days ago is before', () {
      final base = [ew(90, 100), ew(42, 100), ew(30, 99), ew(20, 99), ew(10, 99)];
      expect(plateauRule(snap(e1rm: base)), isEmpty, reason: '42 days ago is in the baseline: 3 recent');
      final out = plateauRule(snap(e1rm: [...base, ew(41, 99)]));
      expect((out.single.evidence as PlateauEvidence).recent, hasLength(4));
    });

    test('workouts older than the baseline weeks are ignored', () {
      // 18 weeks = 126 days before the end of today.
      final rows = [ew(126, 120), ew(125, 100), ew(60, 100), ew(30, 99), ew(20, 99), ew(10, 99), ew(1, 99)];
      final e = plateauRule(snap(e1rm: rows)).single.evidence as PlateauEvidence;
      expect(e.earlierBest.e1rmKg, 100, reason: 'the 120 from 126 days ago is outside the window');
    });

    test('each machine is its own history (D4)', () {
      final a = [ew(60, 100, equipment: 'A'), ew(50, 100, equipment: 'A'), ew(30, 99, equipment: 'A'), ew(20, 99, equipment: 'A')];
      final b = [ew(10, 99, equipment: 'B'), ew(5, 99, equipment: 'B'), ew(3, 99, equipment: 'B'), ew(1, 99, equipment: 'B')];
      expect(plateauRule(snap(e1rm: [...a, ...b])), isEmpty, reason: 'two recent workouts on A, four on B with no baseline');
      final out = plateauRule(snap(e1rm: [...a, ew(10, 99, equipment: 'A'), ew(1, 99, equipment: 'A'), ...b]));
      expect(out.single.key, 'plateau:bench:A');
      expect(out.single.equipmentName, 'Machine A');
    });

    test('more recently trained plateaus come first', () {
      List<E1rmWorkout> lift(String id, int last) =>
          [ew(60, 100, exercise: id), ew(50, 100, exercise: id), for (final d in [30, 20, 10, last]) ew(d, 99, exercise: id)];
      final out = plateauRule(snap(e1rm: [...lift('squat', 5), ...lift('bench', 1)]));
      expect(out.map((i) => i.exerciseId), ['bench', 'squat']);
    });

    test('a further workout at the same level keeps the fingerprint; a new best changes it', () {
      final rows = [ew(60, 100), ew(50, 98), ew(30, 99), ew(20, 100), ew(10, 97), ew(3, 99)];
      final before = plateauRule(snap(e1rm: rows)).single.fingerprint;
      expect(plateauRule(snap(e1rm: [...rows, ew(1, 98)])).single.fingerprint, before);
      expect(plateauRule(snap(e1rm: [...rows, ew(1, 100, session: 'tie')])).single.fingerprint, before, reason: 'a tie');
      expect(plateauRule(snap(e1rm: [ew(60, 100), ew(55, 101), ...rows.skip(1)])).single.fingerprint, isNot(before));
    });
  });

  group('records this week', () {
    WorkoutSet set(String id, double kg, int reps, {SetType type = SetType.working}) => WorkoutSet(
          id: id,
          sessionExerciseId: 'se',
          sortKey: id,
          setType: type,
          load: Load(kg, LoadUnit.kg),
          reps: reps,
          completedAt: DateTime(2026),
        );
    ScopeSession session(String id, int daysAgo, List<WorkoutSet> sets, {String exercise = 'bench'}) => ScopeSession(
          sessionId: id,
          startedAt: at(daysAgo),
          utcOffsetMinutes: 0,
          exerciseId: exercise,
          exerciseName: exercise == 'bench' ? 'Bench press' : 'Squat',
          equipmentId: null,
          equipmentName: null,
          trackingType: TrackingType.weightReps,
          sets: sets,
        );
    final prior = {
      ('bench', null): const PriorBests(
        values: {
          (RecordKind.heaviest, false): 100,
          (RecordKind.e1rm, false): 100 * (1 + 5 / 30),
          (RecordKind.sessionVolume, false): 5000,
        },
        repMax: {false: {5: 100}, true: {}},
        sessions: 4,
      ),
    };

    test('records since Monday become one positive insight with each record as evidence', () {
      final s = snap(
        weekSessions: [session('mon', 2, [set('a', 102.5, 5), set('b', 100, 5)])],
        weekPrior: prior,
      );
      final i = recordsRule(s).single;
      expect(i.key, 'records:2026-03-02');
      expect(i.tone, InsightTone.positive);
      expect(i.exerciseId, 'bench', reason: 'one exercise: tapping opens its progress');
      final e = i.evidence as RecordsEvidence;
      expect(e.since, DateTime.utc(2026, 3, 2));
      expect(e.records.single.bySet.keys, ['a']);
      expect(e.count, 2, reason: 'heaviest and best e1RM');
      expect(i.fingerprint, 'a:e1rm+heaviest');
    });

    test('nothing broken, nothing shown; a warm-up never counts', () {
      expect(recordsRule(snap(weekSessions: [session('mon', 2, [set('a', 100, 5)])], weekPrior: prior)), isEmpty);
      expect(
        recordsRule(snap(weekSessions: [session('mon', 2, [set('w', 140, 5, type: SetType.warmup), set('a', 90, 5)])], weekPrior: prior)),
        isEmpty,
      );
    });

    test('a workout before Monday is not this week; a new record changes the fingerprint', () {
      expect(recordsRule(snap(weekSessions: [session('sun', 3, [set('a', 110, 5)])], weekPrior: prior)), isEmpty);
      final one = recordsRule(snap(weekSessions: [session('mon', 2, [set('a', 102.5, 5)])], weekPrior: prior)).single;
      final two = recordsRule(snap(
        weekSessions: [session('mon', 2, [set('a', 102.5, 5)]), session('wed', 0, [set('c', 105, 5)])],
        weekPrior: prior,
      )).single;
      expect(two.key, one.key);
      expect(two.fingerprint, isNot(one.fingerprint));
    });
  });

  group('muscle gap', () {
    MuscleWeekRow row(String muscle, int weeksAgo, double sets) =>
        MuscleWeekRow(muscleId: muscle, weeksAgo: weeksAgo, sets: sets, lastLocal: at(weeksAgo * 7 + 2));

    test('fires for a muscle trained in 4 of the 8 weeks before and not in the last 14 days', () {
      final s = snap(
        muscleWeeks: [for (final w in [2, 4, 6, 9]) row('hamstrings', w, 3), row('chest', 0, 6), row('chest', 3, 6)],
        workouts: [workout(1), workout(5)],
      );
      final i = muscleGapRule(s).single;
      expect(i.key, 'gap:hamstrings');
      expect(i.muscleName, 'Hamstrings');
      final e = i.evidence as MuscleGapEvidence;
      expect(e.weeks, hasLength(10));
      expect(e.weeks.map((w) => w.sets), [3, 0, 0, 3, 0, 3, 0, 3, 0, 0], reason: 'oldest week first');
      expect(e.weeks.first.start, DateTime.utc(2026, 3, 5).subtract(const Duration(days: 70)));
      expect(e.weeks.last.start, DateTime.utc(2026, 2, 26));
      expect(e.trainedWeeks, 4);
      expect(e.lastTrained, at(16));
      expect(e.recentWorkouts, 2);
      expect(i.fingerprint, day(16));
    });

    test('3 trained weeks are not enough, and sets in the last 14 days mean no gap', () {
      final w = [workout(1), workout(5)];
      expect(muscleGapRule(snap(muscleWeeks: [for (final x in [2, 4, 6]) row('lats', x, 3)], workouts: w)), isEmpty);
      expect(
        muscleGapRule(snap(muscleWeeks: [for (final x in [1, 2, 4, 6, 8]) row('lats', x, 3)], workouts: w)),
        isEmpty,
      );
      expect(
        muscleGapRule(snap(muscleWeeks: [for (final x in [2, 4, 6, 8]) row('lats', x, 0.5)], workouts: w)),
        hasLength(1),
        reason: 'half a set (a secondary muscle) is training',
      );
    });

    test('stays quiet during a break: fewer than 2 workouts in the last 14 days', () {
      final rows = [for (final w in [2, 3, 4, 5]) row('lats', w, 3)];
      expect(muscleGapRule(snap(muscleWeeks: rows, workouts: [workout(3)])), isEmpty);
      expect(muscleGapRule(snap(muscleWeeks: rows, workouts: [workout(3), workout(14)])), isEmpty, reason: '14 days ago is outside');
      expect(muscleGapRule(snap(muscleWeeks: rows, workouts: [workout(3), workout(13)])), hasLength(1));
    });

    test('the most regularly trained muscle comes first', () {
      final out = muscleGapRule(snap(
        muscleWeeks: [for (final w in [2, 3, 4, 5]) row('chest', w, 3), for (final w in [2, 3, 4, 5, 6]) row('lats', w, 3)],
        workouts: [workout(1), workout(5)],
      ));
      expect(out.map((i) => i.muscleId), ['lats', 'chest']);
    });
  });

  group('push/pull balance', () {
    MuscleWeekRow row(String muscle, double sets, {int weeksAgo = 0}) =>
        MuscleWeekRow(muscleId: muscle, weeksAgo: weeksAgo, sets: sets, lastLocal: at(1));

    test('fires at 1.5× with 20 sets in all, listing every push and pull muscle', () {
      final i = balanceRule(snap(muscleWeeks: [row('chest', 8), row('triceps', 4, weeksAgo: 3), row('lats', 8)])).single;
      expect(i.key, 'balance:push-pull');
      expect(i.fingerprint, 'push:1.5');
      final e = i.evidence as BalanceEvidence;
      expect(e.push.map((m) => (m.muscleId, m.sets)), [('chest', 8), ('shoulders', 0), ('triceps', 4)]);
      expect(e.pull.map((m) => (m.muscleId, m.sets)), [('lats', 8), ('biceps', 0)], reason: 'muscles missing from the taxonomy are left out');
      expect(e.larger, BalanceSide.push);
      expect(e.ratio, 1.5);
    });

    test('stays quiet under 20 sets or under 1.5×, and counts only the last 28 days', () {
      expect(balanceRule(snap(muscleWeeks: [row('chest', 11.5), row('lats', 8)])), isEmpty, reason: '19.5 sets');
      expect(balanceRule(snap(muscleWeeks: [row('chest', 11.9), row('lats', 8.1)])), isEmpty, reason: '1.47×');
      expect(balanceRule(snap(muscleWeeks: [row('chest', 8), row('chest', 4, weeksAgo: 4), row('lats', 8)])), isEmpty);
    });

    test('pull can be the larger side; no push at all is still a ratio', () {
      final i = balanceRule(snap(muscleWeeks: [row('lats', 15), row('biceps', 6)])).single;
      expect((i.evidence as BalanceEvidence).larger, BalanceSide.pull);
      expect(i.fingerprint, 'pull:all');
      final two = balanceRule(snap(muscleWeeks: [row('lats', 16), row('chest', 8)])).single;
      expect(two.fingerprint, 'pull:2.0');
    });
  });

  group('volume jump', () {
    test('fires at 50% above the 4-week average with workouts in 3 of those weeks', () {
      // Weeks are 7-day spans ending today: 0–6 days ago, 7–13, 14–20, 21–27, 28–34.
      final w = [workout(30), workout(20), workout(10), workout(2, volumeKg: 1125)];
      final i = volumeJumpRule(snap(workouts: w)).single;
      expect(i.key, 'volume');
      final e = i.evidence as VolumeJumpEvidence;
      expect(e.weeks.map((x) => x.volumeKg), [1000, 0, 1000, 1000, 1125]);
      expect(e.weeks.map((x) => x.workouts), [1, 0, 1, 1, 1]);
      expect(e.average, 750);
      expect(e.increase, closeTo(0.5, 1e-9));
      expect(e.weeks.last.start, DateTime.utc(2026, 2, 26));
      expect(i.fingerprint, '2026-03-02:50');
    });

    test('stays quiet just under 50%, or with only 2 trained weeks', () {
      expect(volumeJumpRule(snap(workouts: [workout(30), workout(20), workout(10), workout(2, volumeKg: 1124)])), isEmpty);
      expect(volumeJumpRule(snap(workouts: [workout(30), workout(10), workout(2, volumeKg: 5000)])), isEmpty);
    });

    test('a workout 35 days ago is outside the baseline', () {
      final e = volumeJumpRule(snap(workouts: [workout(35), workout(34), workout(20), workout(10), workout(2, volumeKg: 2000)]))
          .single
          .evidence as VolumeJumpEvidence;
      expect(e.weeks.first.workouts, 1);
    });
  });

  group('sleep below usual', () {
    List<SleepNight> nights(Iterable<int> daysAgo, int minutes) => [for (final d in daysAgo) SleepNight(day: day(d), minutes: minutes)];
    final baseline = nights([for (var d = 7; d < 21; d++) d], 405);

    test('fires with 5 recent nights 45 minutes below 14 earlier ones', () {
      final recent = nights([0, 1, 2, 3, 4], 360);
      final i = sleepRule(snap(sleep: [...baseline.reversed, ...recent.reversed])).single;
      expect(i.key, 'sleep');
      expect(i.tone, InsightTone.neutral);
      final e = i.evidence as SleepEvidence;
      expect(e.recent, hasLength(5));
      expect(e.baseline, hasLength(14));
      expect(e.recentAverage, 360);
      expect(e.baselineAverage, 405);
      expect(i.fingerprint, '2026-03-02:45');
    });

    test('stays quiet below each threshold', () {
      expect(sleepRule(snap(sleep: [...baseline, ...nights([0, 1, 2, 3], 300)])), isEmpty, reason: '4 nights');
      expect(sleepRule(snap(sleep: [...baseline.skip(1), ...nights([0, 1, 2, 3, 4], 300)])), isEmpty, reason: '13 nights');
      expect(sleepRule(snap(sleep: [...baseline, ...nights([0, 1, 2, 3, 4], 361)])), isEmpty, reason: '44 minutes');
    });

    test('the windows: 7 days with today, then 28 days before', () {
      final recent = nights([0, 1, 2, 3, 6], 300);
      final old = nights([for (var d = 21; d < 35; d++) d], 405);
      final e = sleepRule(snap(sleep: [...old, ...recent])).single.evidence as SleepEvidence;
      expect(e.recent.map((n) => n.day), contains(day(6)));
      expect(e.baseline.map((n) => n.day), contains(day(34)));
      expect(sleepRule(snap(sleep: [...nights([for (var d = 22; d < 36; d++) d], 405), ...recent])), isEmpty,
          reason: '35 days ago is outside: 13 nights');
    });
  });

  test('every rule in the documented order, positive first', () {
    final s = snap(
      e1rm: [ew(60, 100), ew(50, 98), ew(30, 99), ew(20, 100), ew(10, 97), ew(1, 99.5)],
      weekSessions: [
        ScopeSession(
          sessionId: 'mon',
          startedAt: at(2),
          utcOffsetMinutes: 0,
          exerciseId: 'squat',
          exerciseName: 'Squat',
          equipmentId: null,
          equipmentName: null,
          trackingType: TrackingType.weightReps,
          sets: [
            WorkoutSet(
              id: 'x',
              sessionExerciseId: 'se',
              sortKey: 'a',
              setType: SetType.working,
              load: const Load(140, LoadUnit.kg),
              reps: 3,
              completedAt: DateTime(2026),
            ),
          ],
        ),
      ],
      weekPrior: {
        ('squat', null): const PriorBests(values: {(RecordKind.heaviest, false): 130}, repMax: {false: {}, true: {}}, sessions: 2),
      },
      workouts: [workout(30), workout(20), workout(10), workout(2, volumeKg: 3000), workout(1)],
      muscleWeeks: [
        for (final w in [2, 3, 4, 5]) MuscleWeekRow(muscleId: 'hamstrings', weeksAgo: w, sets: 4, lastLocal: at(w * 7)),
        MuscleWeekRow(muscleId: 'chest', weeksAgo: 0, sets: 20, lastLocal: at(1)),
      ],
      sleep: [
        for (var d = 7; d < 21; d++) SleepNight(day: day(d), minutes: 450),
        for (var d = 0; d < 5; d++) SleepNight(day: day(d), minutes: 380),
      ],
    );
    expect(computeInsights(s).map((i) => i.rule), [
      InsightRule.records,
      InsightRule.plateau,
      InsightRule.volumeJump,
      InsightRule.sleepBelow,
      InsightRule.muscleGap,
      InsightRule.balance,
    ]);
  });

  test('a dismissed insight is hidden only while its fingerprint matches', () {
    final rows = [ew(60, 100), ew(50, 98), ew(30, 99), ew(20, 100), ew(10, 97), ew(1, 99.5)];
    final i = plateauRule(snap(e1rm: rows)).single;
    expect(splitDismissed([i], {i.key: i.fingerprint}).current, isEmpty);
    expect(splitDismissed([i], {i.key: i.fingerprint}).dismissed, [i]);
    expect(splitDismissed([i], {i.key: 'older'}).current, [i]);
    expect(splitDismissed([i], const {}).current, [i]);
  });
}
