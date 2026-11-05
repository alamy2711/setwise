import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/equipment/data/drift_equipment_repository.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';
import 'package:setwise/features/insights/data/drift_insights_repository.dart';
import 'package:setwise/features/insights/domain/insight.dart';
import 'package:setwise/features/insights/domain/insight_rules.dart';
import 'package:setwise/features/progress/data/drift_analytics_repository.dart';
import 'package:setwise/features/progress/domain/e1rm.dart';
import 'package:setwise/features/recovery/data/drift_recovery_repository.dart';
import 'package:setwise/features/recovery/domain/recovery.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/db.dart';

/// A logged set: load, reps, unit, and whether it is a warm-up.
class S {
  const S(this.load, this.reps, {this.unit = LoadUnit.kg, this.warmup = false});

  final double load;
  final int reps;
  final LoadUnit unit;
  final bool warmup;
}

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late DriftWorkoutRepository workouts;
  late DriftInsightsRepository repo;
  late String machineA;
  late String machineB;
  late Map<String, String> ids;

  /// Wednesday 4 March 2026, evening. The week started on Monday 2 March.
  final now = DateTime(2026, 3, 4, 20);
  DateTime ago(int days, {int hour = 18}) => DateTime(now.year, now.month, now.day - days, hour);

  setUp(() async {
    clock = testClock(now);
    db = await seededDb(clock: clock);
    workouts = DriftWorkoutRepository(db, clock);
    repo = DriftInsightsRepository(db, DriftAnalyticsRepository(db), clock);
    final equipment = DriftEquipmentRepository(db, clock);
    machineA = await equipment.createEquipment(const EquipmentDraft(name: 'Press A', equipmentKindId: 'machine'));
    machineB = await equipment.createEquipment(const EquipmentDraft(name: 'Press B', equipmentKindId: 'machine'));
    final rows = await db.select(db.exercises).get();
    ids = {for (final r in rows) r.sourceKey!: r.id};
  });
  tearDown(() => db.close());

  /// Logs a finished workout at [at]. Returns the session id.
  Future<String> log(DateTime at, Map<(String, String?), List<S>> exercises) async {
    final back = clock.current;
    clock.current = at;
    final s = await workouts.startSession();
    for (final MapEntry(key: (key, equipment), value: sets) in exercises.entries) {
      final se = await workouts.addExercise(s, ids[key]!, equipmentId: equipment);
      var setIds = (await workouts.getSession(s))!.exercises.firstWhere((e) => e.id == se).sets.map((x) => x.id).toList();
      while (setIds.length < sets.length) {
        setIds = [...setIds, await workouts.addSet(se)];
      }
      for (var i = 0; i < sets.length; i++) {
        await workouts.completeSet(
          setIds[i],
          patch: SetPatch(
            setType: sets[i].warmup ? SetType.warmup : SetType.working,
            load: Load(sets[i].load, sets[i].unit),
            reps: sets[i].reps,
          ),
        );
      }
    }
    clock.current = at.add(const Duration(minutes: 50));
    await workouts.finishSession(s);
    clock.current = back;
    return s;
  }

  Future<List<Insight>> insights() async => computeInsights(await repo.loadSnapshot(today: now, formula: E1rmFormula.epley));

  test('plateau from the log: warm-ups and pin-position loads never count, and each machine is its own', () async {
    // Earlier best: 100 × 5 on Press A, 60 and 50 days ago.
    await log(ago(60), {('wger:bench', machineA): [const S(100, 5)]});
    final earlier = await log(ago(50), {('wger:bench', machineA): [const S(95, 5)]});
    // Four recent workouts at or below it, each with a heavy warm-up; one also logs a pin position.
    for (final d in [30, 20, 10]) {
      await log(ago(d), {('wger:bench', machineA): [const S(140, 5, warmup: true), const S(97.5, 5)]});
    }
    final last = await log(ago(2), {
      ('wger:bench', machineA): [const S(150, 3, warmup: true), const S(100, 5), const S(400, 5, unit: LoadUnit.level)],
    });
    // Press B: a different machine, recent workouts only, much heavier.
    for (final d in [25, 15, 5, 1]) {
      await log(ago(d), {('wger:bench', machineB): [const S(130, 5)]});
    }

    final plateaus = (await insights()).where((i) => i.rule == InsightRule.plateau).toList();
    expect(plateaus, hasLength(1));
    final i = plateaus.single;
    expect(i.key, 'plateau:${ids['wger:bench']}:$machineA');
    expect(i.exerciseName, 'Bench press');
    expect(i.equipmentName, 'Press A');
    final e = i.evidence as PlateauEvidence;
    expect(e.recent.map((w) => (w.loadKg, w.reps)), [(97.5, 5), (97.5, 5), (97.5, 5), (100.0, 5)]);
    expect(e.recent.last.sessionId, last);
    expect(e.earlierBest.e1rmKg, closeTo(E1rmFormula.epley.estimate(100, 5)!, 1e-9));
    expect(e.earlierBest.local, DateTime.utc(2026, 1, 3, 18), reason: 'the first workout to reach the best');
    expect(e.earlierWorkouts, 2);
    expect(i.fingerprint, isNot(contains(earlier)));
  });

  test('records this week: against bests from before Monday, warm-ups left out', () async {
    await log(ago(20), {('wger:squat', null): [const S(120, 5)]});
    await log(ago(3), {('wger:squat', null): [const S(125, 5)]}); // Sunday, last week
    expect((await insights()).where((i) => i.rule == InsightRule.records), isEmpty, reason: 'nothing logged this week');

    await log(ago(2), {('wger:squat', null): [const S(200, 1, warmup: true), const S(120, 5)]});
    expect((await insights()).where((i) => i.rule == InsightRule.records), isEmpty, reason: 'only the warm-up beat 125');

    final wed = await log(ago(0, hour: 9), {('wger:squat', null): [const S(127.5, 5)]});
    final i = (await insights()).firstWhere((i) => i.rule == InsightRule.records);
    expect(i.key, 'records:2026-03-02');
    expect(i.tone, InsightTone.positive);
    final e = i.evidence as RecordsEvidence;
    expect(e.records.single.session.sessionId, wed);
    expect(e.records.single.kinds.map((k) => k.name), containsAll(['heaviest', 'e1rm']));

    // A heavier workout added before the week: the bests from before Monday are read again.
    await log(ago(10), {('wger:squat', null): [const S(130, 5)]});
    expect((await insights()).where((i) => i.rule == InsightRule.records), isEmpty);
  });

  test('muscle weeks and the gap rule: weekly sets per muscle, quiet during a break', () async {
    // Lat pulldown in 4 of the 8 weeks before the last 14 days; bench twice in the last 14 days.
    for (final d in [16, 25, 40, 60]) {
      await log(ago(d), {('wger:pulldown', null): [const S(60, 10), const S(60, 10), const S(20, 10, warmup: true)]});
    }
    await log(ago(70), {('wger:pulldown', null): [const S(60, 10)]}); // outside the 10 weeks
    await log(ago(3), {('wger:bench', null): [const S(100, 5)]});
    expect((await insights()).where((i) => i.rule == InsightRule.muscleGap), isEmpty, reason: 'one workout: a break');

    await log(ago(1), {('wger:bench', null): [const S(100, 5)]});
    final gap = (await insights()).singleWhere((i) => i.rule == InsightRule.muscleGap);
    expect(gap.key, 'gap:lats');
    expect(gap.muscleName, 'Lats');
    final e = gap.evidence as MuscleGapEvidence;
    // Weeks ending today: 16 days ago is 2 weeks back, 25 → 3, 40 → 5, 60 → 8.
    expect(e.weeks.map((w) => w.sets), [0, 2, 0, 0, 2, 0, 2, 2, 0, 0]);
    expect(e.lastTrained, DateTime.utc(2026, 2, 16, 18));
    expect(e.recentWorkouts, 2);
    expect(gap.fingerprint, '2026-02-16');

    final snapshot = await repo.loadSnapshot(today: now, formula: E1rmFormula.epley);
    final triceps = snapshot.muscleWeeks.where((r) => r.muscleId == 'triceps').toList();
    expect(triceps.map((r) => (r.weeksAgo, r.sets)), [(0, 1.0)], reason: 'secondary muscles count half a set');
  });

  test('volume jump counts working sets in kg only', () async {
    for (final d in [30, 20, 10]) {
      await log(ago(d), {('wger:squat', null): [const S(100, 10)]});
    }
    await log(ago(2), {
      ('wger:squat', null): [const S(100, 10), const S(100, 5), const S(200, 10, warmup: true)],
      ('wger:chestpress', machineA): [const S(50, 10, unit: LoadUnit.level)],
    });
    final i = (await insights()).singleWhere((i) => i.rule == InsightRule.volumeJump);
    final e = i.evidence as VolumeJumpEvidence;
    expect(e.weeks.map((w) => w.volumeKg), [1000, 0, 1000, 1000, 1500]);
    expect(e.increase, closeTo(1, 1e-9), reason: '1,500 kg against an average of 750 kg');
  });

  test('sleep comes from check-ins over the last 35 days', () async {
    final checkins = DriftRecoveryRepository(db, clock);
    String key(int d) => dayKey(DateTime(now.year, now.month, now.day - d));
    for (var d = 0; d < 40; d++) {
      await checkins.save(DailyCheckin(day: key(d), sleep: Duration(minutes: d < 7 ? 400 : 460)));
    }
    await checkins.save(DailyCheckin(day: key(3), energy: 3)); // no sleep that night
    final snapshot = await repo.loadSnapshot(today: now, formula: E1rmFormula.epley);
    expect(snapshot.sleep.first.day, key(34));
    expect(snapshot.sleep.last.day, key(0));
    expect(snapshot.sleep, hasLength(34));
    final e = sleepRule(snapshot).single.evidence as SleepEvidence;
    expect(e.recent, hasLength(6));
    expect(e.drop, 60);
  });

  test('dismissal hides an insight until its fingerprint changes; restore brings it back', () async {
    for (final d in [60, 50, 30, 20, 10, 5]) {
      await log(ago(d), {('wger:bench', null): [const S(100, 5)]});
    }
    var all = await insights();
    final plateau = all.singleWhere((i) => i.rule == InsightRule.plateau);
    await repo.dismiss(plateau);
    var dismissed = await repo.watchDismissals().first;
    expect(dismissed, {plateau.key: plateau.fingerprint});
    expect(splitDismissed(all, dismissed).current.where((i) => i.rule == InsightRule.plateau), isEmpty);

    // Another workout at the same level: same evidence that matters, still hidden.
    await log(ago(1), {('wger:bench', null): [const S(100, 5)]});
    all = await insights();
    expect(splitDismissed(all, dismissed).current.where((i) => i.rule == InsightRule.plateau), isEmpty);

    // Restore shows it again.
    await repo.restore(plateau.key);
    dismissed = await repo.watchDismissals().first;
    expect(dismissed, isEmpty);
    expect(splitDismissed(all, dismissed).current.where((i) => i.rule == InsightRule.plateau), hasLength(1));

    // Dismiss again, then the earlier best changes: it comes back.
    await repo.dismiss(all.singleWhere((i) => i.rule == InsightRule.plateau));
    await log(ago(55), {('wger:bench', null): [const S(102.5, 5)]});
    all = await insights();
    dismissed = await repo.watchDismissals().first;
    final back = splitDismissed(all, dismissed).current.where((i) => i.rule == InsightRule.plateau);
    expect(back, hasLength(1));
  });

  test('every query is bounded: workouts older than the windows are never read', () async {
    await log(ago(400), {('wger:bench', null): [const S(200, 5)]});
    final s = await repo.loadSnapshot(today: now, formula: E1rmFormula.epley);
    expect(s.e1rm, isEmpty);
    expect(s.workouts, isEmpty);
    expect(s.muscleWeeks, isEmpty);
    expect(s.weekSessions, isEmpty);
  });

  test('the check-ins signal changes on save', () async {
    final first = await repo.watchCheckinsVersion().first;
    await DriftRecoveryRepository(db, clock).save(const DailyCheckin(day: '2026-03-04', sleep: Duration(hours: 7)));
    expect(await repo.watchCheckinsVersion().first, isNot(first));
  });
}
