import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/dev_catalog/data/synthetic_history.dart';
import 'package:setwise/features/equipment/data/drift_equipment_repository.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';
import 'package:setwise/features/progress/data/drift_analytics_repository.dart';
import 'package:setwise/features/progress/domain/e1rm.dart';
import 'package:setwise/features/progress/domain/records.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/db.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late DriftWorkoutRepository workouts;
  late DriftAnalyticsRepository repo;
  late String machineA;
  late String machineB;
  late Map<String, String> ids;

  setUp(() async {
    clock = testClock(DateTime(2026, 3, 2, 18));
    db = await seededDb(clock: clock);
    workouts = DriftWorkoutRepository(db, clock);
    repo = DriftAnalyticsRepository(db);
    final equipment = DriftEquipmentRepository(db, clock);
    machineA = await equipment.createEquipment(const EquipmentDraft(name: 'Press A', equipmentKindId: 'machine'));
    machineB = await equipment.createEquipment(const EquipmentDraft(name: 'Press B', equipmentKindId: 'machine'));
    final rows = await db.select(db.exercises).get();
    ids = {for (final r in rows) r.sourceKey!: r.id};
  });
  tearDown(() => db.close());

  /// Logs a finished workout at [at] with each exercise's sets as (kg, reps), warm-up first when
  /// [warmup] is set. Returns the session id.
  Future<String> log(
    DateTime at,
    Map<(String, String?), List<(double, int)>> exercises, {
    bool warmup = false,
    int minutes = 60,
  }) async {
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
            setType: warmup && i == 0 ? SetType.warmup : SetType.working,
            load: Load(sets[i].$1, LoadUnit.kg),
            reps: sets[i].$2,
          ),
        );
      }
    }
    clock.current = at.add(Duration(minutes: minutes));
    await workouts.finishSession(s);
    return s;
  }

  test('session stats count work sets, reps and volume; warm-ups and the active workout are left out', () async {
    await log(DateTime(2026, 3, 2, 18), {
      ('wger:bench', null): [(40, 10), (100, 5), (100, 5)],
      ('wger:pullup', null): [(0, 6), (0, 8)], // bodyweight: no volume; the first set is a warm-up
    }, warmup: true);
    clock.current = DateTime(2026, 3, 3, 18);
    final active = await workouts.startSession();
    final se = await workouts.addExercise(active, ids['wger:bench']!);
    await workouts.completeSet((await workouts.getSession(active))!.exercises.single.sets.first.id,
        patch: const SetPatch(load: Load(200, LoadUnit.kg), reps: 1));
    expect(se, isNotEmpty);

    final stats = await repo.sessionStats();
    expect(stats, hasLength(1));
    final s = stats.single;
    expect(s.sets, 3, reason: 'two bench working sets and one pull-up set; the warm-up is out');
    expect(s.reps, 18);
    expect(s.volumeKg, 1000);
    expect(s.duration, const Duration(minutes: 60));
  });

  test('ranges use the local day the workout started on', () async {
    await log(DateTime(2026, 3, 1, 23, 30), {('wger:bench', null): [(100, 5)]});
    await log(DateTime(2026, 3, 2, 0, 30), {('wger:bench', null): [(100, 5)]});
    final march1 = await repo.sessionStats(from: DateTime.utc(2026, 3, 1), to: DateTime.utc(2026, 3, 2));
    final march2 = await repo.sessionStats(from: DateTime.utc(2026, 3, 2), to: DateTime.utc(2026, 3, 3));
    expect(march1, hasLength(1));
    expect(march2, hasLength(1));
    expect(march1.single.localStart.hour, 23);
  });

  test('deleted workouts are ignored everywhere and come back when restored', () async {
    final s = await log(DateTime(2026, 3, 2, 18), {('wger:bench', null): [(100, 5)]});
    await workouts.moveToTrash(s);
    expect(await repo.sessionStats(), isEmpty);
    expect(await repo.scopeSessions(), isEmpty);
    expect(await repo.trainedExercises(), isEmpty);
    await workouts.restoreFromTrash(s);
    expect(await repo.sessionStats(), hasLength(1));
  });

  test('muscle distribution: primary muscles count a set fully, secondary ones half', () async {
    await log(DateTime(2026, 3, 2, 18), {
      ('wger:bench', null): [(100, 5), (100, 5)], // chest primary, triceps secondary
      ('wger:pulldown', null): [(60, 10)], // lats
    });
    final shares = {for (final m in await repo.muscleSets()) m.muscleId: m.sets};
    expect(shares, {'chest': 2.0, 'triceps': 1.0, 'lats': 1.0});
  });

  test('most trained and e1RM samples', () async {
    await log(DateTime(2026, 3, 2, 18), {('wger:bench', null): [(100, 5), (100, 5)], ('wger:squat', null): [(120, 5)]});
    await log(DateTime(2026, 3, 5, 18), {('wger:bench', null): [(105, 5)]});
    final counts = await repo.exerciseCounts();
    expect(counts.first.name, 'Bench press');
    expect(counts.first.sets, 3);
    expect(counts.first.sessions, 2);

    final samples = await repo.e1rmSamples(E1rmFormula.epley);
    final bench = samples.where((s) => s.exerciseId == ids['wger:bench']).toList()
      ..sort((a, b) => a.localStart.compareTo(b.localStart));
    expect(bench.map((s) => s.e1rmKg), [closeTo(E1rmFormula.epley.estimate(100, 5)!, 1e-9), closeTo(122.5, 1e-9)]);
    final brzycki = await repo.e1rmSamples(E1rmFormula.brzycki);
    expect(brzycki.map((s) => s.e1rmKg), contains(closeTo(E1rmFormula.brzycki.estimate(105, 5)!, 1e-9)));
  });

  test('SQL and Dart e1RM agree for every rep count', () async {
    for (final f in E1rmFormula.values) {
      for (var reps = 0; reps <= 14; reps++) {
        final row = await db.customSelect('SELECT ${f.sql('97.5', '$reps')} AS e').getSingle();
        final sql = row.read<double?>('e');
        final dart = f.estimate(97.5, reps);
        if (dart == null) {
          expect(sql, isNull, reason: '$f $reps');
        } else {
          expect(sql, closeTo(dart, 1e-9), reason: '$f $reps');
        }
      }
    }
  });

  test('scope sessions are per machine, oldest first, and records follow them (D4)', () async {
    await log(DateTime(2026, 3, 2, 18), {('wger:chestpress', machineA): [(50, 10)]});
    await log(DateTime(2026, 3, 4, 18), {('wger:chestpress', machineB): [(80, 10)]});
    final s3 = await log(DateTime(2026, 3, 6, 18), {('wger:chestpress', machineA): [(55, 10)]});

    final all = await repo.scopeSessions(exerciseId: ids['wger:chestpress']);
    expect(all.map((s) => s.equipmentName), ['Press A', 'Press B', 'Press A']);
    final onA = await repo.scopeSessions(exerciseId: ids['wger:chestpress'], equipmentId: machineA, matchEquipment: true);
    expect(onA, hasLength(2));
    final before = await repo.scopeSessions(
      exerciseId: ids['wger:chestpress'],
      equipmentId: machineA,
      matchEquipment: true,
      before: DateTime(2026, 3, 6, 18),
    );
    expect(before, hasLength(1));

    // 55 on A is a record on A even though B has seen 80.
    final records = recordHistory(all);
    expect(records.single.session.sessionId, s3);
    expect(records.single.kinds, contains(RecordKind.heaviest));
  });

  test('trained exercises list the most recent first with session counts', () async {
    await log(DateTime(2026, 3, 2, 18), {('wger:squat', null): [(100, 5)]});
    await log(DateTime(2026, 3, 4, 18), {('wger:bench', null): [(80, 5)], ('wger:squat', null): [(105, 5)]});
    await log(DateTime(2026, 3, 6, 18), {('wger:bench', null): [(82.5, 5)]});
    final list = await repo.trainedExercises();
    expect(list.map((e) => e.name), ['Bench press', 'Squat']);
    expect(list.map((e) => e.sessions), [2, 2]);
    expect(list.first.lastLocal.day, 6);
    expect(await repo.firstWorkoutLocal(), DateTime.utc(2026, 3, 2, 18));
  });

  test('history volume leaves out assisted loads, like the analytics', () async {
    final rows = await db.select(db.exercises).get();
    final pullup = rows.firstWhere((r) => r.sourceKey == 'wger:pullup');
    await (db.update(db.exercises)..where((t) => t.id.equals(pullup.id))).write(
      const ExercisesCompanion(trackingType: Value('assisted_bodyweight')),
    );
    await log(DateTime(2026, 3, 2, 18), {('wger:pullup', null): [(30, 8)], ('wger:bench', null): [(100, 5)]});
    final summary = await workouts.watchHistory().first;
    expect(summary.single.volumeKg, 500);
    expect((await repo.sessionStats()).single.volumeKg, 500);
  });

  test('records seeded from SQL aggregates match a full replay (synthetic year)', () async {
    await generateSyntheticHistory(db, end: DateTime(2026, 3, 1), years: 1, seed: 7);
    // Add other tracking types and machines so every rule is exercised.
    await log(DateTime(2026, 3, 2, 18), {('wger:pullup', null): [(0, 8), (0, 10)], ('wger:chestpress', machineA): [(50, 10)]});
    await log(DateTime(2026, 3, 4, 18), {('wger:pullup', null): [(0, 11)], ('wger:chestpress', machineA): [(52.5, 10), (50, 12)]});
    for (final f in E1rmFormula.values) {
      final all = await repo.scopeSessions();
      final cutoff = DateTime.utc(2025, 9, 1);
      String key(SessionRecords r) =>
          '${r.session.sessionId}/${r.session.exerciseId}/${r.session.equipmentId}/${r.bySet}/${r.volume}';
      final replay = recordHistory(all, formula: f).where((r) => !r.session.localStart.isBefore(cutoff)).map(key).toList();
      final prior = await repo.priorBests(f, beforeLocal: cutoff);
      final window = await repo.scopeSessions(fromLocal: cutoff);
      final seeded = recordHistory(window, formula: f, prior: prior).map(key).toList();
      expect(replay, isNotEmpty);
      expect(seeded, replay, reason: f.name);
    }
  });

  test('every change to a finished workout changes the version; the workout in progress does not', () async {
    final s = await log(DateTime(2026, 3, 2, 18), {('wger:bench', null): [(100, 5), (100, 5)]});
    var session = (await workouts.getSession(s))!;
    final entry = session.exercises.single;
    final setId = entry.sets.first.id;
    Future<String> version() => repo.watchVersion().first;
    Future<void> changes(String what, Future<Object?> Function() body) async {
      final before = await version();
      clock.advance(const Duration(seconds: 1));
      await body();
      expect(await version(), isNot(before), reason: what);
    }

    await changes('updateSet', () => workouts.updateSet(setId, const SetPatch(reps: 6)));
    await changes('uncompleteSet', () => workouts.uncompleteSet(setId));
    await changes('completeSet', () => workouts.completeSet(setId));
    await changes('addSet', () => workouts.addSet(entry.id));
    await changes('duplicateSet', () => workouts.duplicateSet(setId));
    late WorkoutSet removed;
    await changes('removeSet', () async => removed = await workouts.removeSet(setId));
    await changes('restoreSet', () => workouts.restoreSet(removed));
    await changes('setExerciseNotes', () => workouts.setExerciseNotes(entry.id, 'Paused reps'));
    await changes('setExerciseRest', () => workouts.setExerciseRest(entry.id, 120));
    await changes('changeEquipment', () => workouts.changeEquipment(entry.id, machineA));
    await changes('addExercise', () => workouts.addExercise(s, ids['wger:squat']!));
    session = (await workouts.getSession(s))!;
    await changes('moveExercise', () => workouts.moveExercise(session.exercises.last.id, 0));
    session = (await workouts.getSession(s))!;
    await changes('supersetWithNext', () => workouts.supersetWithNext(session.exercises.first.id));
    await changes('leaveSuperset', () => workouts.leaveSuperset(session.exercises.first.id));
    late SessionExercise gone;
    await changes('removeExercise', () async => gone = await workouts.removeExercise(session.exercises.last.id));
    await changes('restoreExercise', () => workouts.restoreExercise(gone));
    await changes('updateSessionInfo', () => workouts.updateSessionInfo(s, title: 'Push'));
    await changes('moveToTrash', () => workouts.moveToTrash(s));
    await changes('restoreFromTrash', () => workouts.restoreFromTrash(s));

    clock.current = DateTime(2026, 3, 3, 18);
    final active = await workouts.startSession();
    final before = await version();
    final se = await workouts.addExercise(active, ids['wger:bench']!);
    final first = (await workouts.getSession(active))!.exercises.single.sets.first.id;
    await workouts.completeSet(first, patch: const SetPatch(load: Load(120, LoadUnit.kg), reps: 3));
    await workouts.addSet(se);
    expect(await version(), before, reason: 'the workout in progress is invisible to analytics');
    await workouts.finishSession(active);
    expect(await version(), isNot(before));
  });
}
