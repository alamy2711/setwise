import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/equipment/data/drift_equipment_repository.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/db.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late DriftWorkoutRepository repo;
  late String machineA;
  late String machineB;

  setUp(() async {
    clock = testClock();
    db = await seededDb(clock: clock);
    repo = DriftWorkoutRepository(db, clock);
    final equipment = DriftEquipmentRepository(db, clock);
    machineA = await equipment.createEquipment(const EquipmentDraft(name: 'Chest press A', equipmentKindId: 'machine'));
    machineB = await equipment.createEquipment(const EquipmentDraft(name: 'Chest press B', equipmentKindId: 'machine'));
  });
  tearDown(() => db.close());

  /// Logs a finished workout of one exercise with [sets] as (kg, reps), [hoursLater] after now.
  Future<String> logWorkout(
    String exerciseId, {
    String? equipmentId,
    required List<(double, int)> sets,
    SetType firstType = SetType.working,
  }) async {
    final s = await repo.startSession();
    final se = await repo.addExercise(s, exerciseId, equipmentId: equipmentId);
    final session = (await repo.getSession(s))!;
    var setIds = session.exercises.single.sets.map((x) => x.id).toList();
    while (setIds.length < sets.length) {
      setIds = [...setIds, await repo.addSet(se)];
    }
    for (var i = 0; i < sets.length; i++) {
      clock.advance(const Duration(minutes: 2));
      await repo.completeSet(
        setIds[i],
        patch: SetPatch(
          setType: i == 0 ? firstType : SetType.working,
          load: Load(sets[i].$1, LoadUnit.kg),
          reps: sets[i].$2,
        ),
      );
    }
    clock.advance(const Duration(minutes: 5));
    await repo.finishSession(s);
    clock.advance(const Duration(hours: 3));
    return s;
  }

  group('sessions', () {
    test('only one workout can be active, enforced by the app and by the database', () async {
      final first = await repo.startSession();
      await expectLater(repo.startSession(), throwsA(isA<ActiveSessionExists>()));
      // The partial unique index catches a second active row even if the app check is bypassed.
      await expectLater(
        db.into(db.workoutSessions).insert(WorkoutSessionsCompanion.insert(
              id: 'rogue',
              status: 'active',
              startedAt: 0,
              utcOffsetMinutes: 0,
              createdAt: 0,
              updatedAt: 0,
            )),
        throwsA(anything),
      );
      await repo.finishSession(first);
      expect(await repo.startSession(), isNot(first));
    });

    test('records the UTC offset at start', () async {
      final id = await repo.startSession();
      expect((await repo.getSession(id))!.utcOffsetMinutes, clock.now().timeZoneOffset.inMinutes);
    });

    test('finishing removes empty unticked sets and empty exercises, keeps entered values', () async {
      final s = await repo.startSession();
      final bench = await repo.addExercise(s, 'wger:bench');
      await repo.addExercise(s, 'wger:squat'); // left untouched
      final setA = (await repo.getSession(s))!.exercises.first.sets.single.id;
      final setB = await repo.addSet(bench);
      await repo.addSet(bench); // empty
      await repo.completeSet(setA, patch: const SetPatch(load: Load(60, LoadUnit.kg), reps: 8));
      await repo.updateSet(setB, const SetPatch(load: Load(62.5, LoadUnit.kg))); // typed, not ticked
      await repo.finishSession(s);

      final done = (await repo.getSession(s))!;
      expect(done.status, SessionStatus.finished);
      expect(done.endedAt, isNotNull);
      expect(done.exercises.map((e) => e.exerciseId), ['wger:bench']);
      expect(done.exercises.single.sets.map((x) => x.id), [setA, setB]);
    });

    test('discarding a workout with nothing ticked deletes it; with ticked sets it goes to the trash', () async {
      final empty = await repo.startSession();
      await repo.addExercise(empty, 'wger:bench');
      await repo.discardActive(empty);
      expect(await repo.getSession(empty), isNull);

      final s = await repo.startSession();
      await repo.addExercise(s, 'wger:bench');
      final set = (await repo.getSession(s))!.exercises.single.sets.single.id;
      await repo.completeSet(set, patch: const SetPatch(load: Load(60, LoadUnit.kg), reps: 5));
      await repo.discardActive(s);
      final trashed = (await repo.getSession(s))!;
      expect(trashed.deletedAt, isNotNull);
      expect(trashed.status, SessionStatus.finished);
      expect(await repo.getActive(), isNull);
      expect(await repo.watchTrash().first, hasLength(1));
    });

    test('the rest timer end time is stored with the session', () async {
      final s = await repo.startSession();
      final ends = clock.now().add(const Duration(seconds: 90));
      await repo.setRestTimer(s, endsAt: ends, total: const Duration(seconds: 90));
      final active = (await repo.getActive())!;
      expect(active.restTimerEndsAt, ends);
      expect(active.restTimerTotal, const Duration(seconds: 90));
      await repo.clearRestTimer(s);
      expect((await repo.getActive())!.restTimerEndsAt, isNull);
    });
  });

  group('sets', () {
    late String session;
    late String se;

    setUp(() async {
      session = await repo.startSession();
      se = await repo.addExercise(session, 'wger:bench');
    });

    List<WorkoutSet> sets(WorkoutSession s) => s.exercises.single.sets;

    test('lb loads get a kg value for analytics; level loads do not', () async {
      final a = sets((await repo.getSession(session))!).single.id;
      final b = await repo.addSet(se);
      await repo.updateSet(a, const SetPatch(load: Load(100, LoadUnit.lb), reps: 5));
      await repo.updateSet(b, const SetPatch(load: Load(7, LoadUnit.level), reps: 5));
      final rows = await (db.select(db.workoutSets)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).get();
      expect(rows[0].loadKg, closeTo(45.359237, 1e-9));
      expect(rows[0].loadValue, 100, reason: 'stored exactly as entered (D3)');
      expect(rows[1].loadKg, isNull);
    });

    test('rpe accepts half steps from 1 to 10 only', () async {
      final a = sets((await repo.getSession(session))!).single.id;
      await repo.updateSet(a, const SetPatch(rpe: 8.5));
      await expectLater(repo.updateSet(a, const SetPatch(rpe: 8.3)), throwsA(anything));
      await expectLater(repo.updateSet(a, const SetPatch(rpe: 11)), throwsA(anything));
    });

    test('duplicate inserts right after the source; remove and restore round-trip', () async {
      final a = sets((await repo.getSession(session))!).single.id;
      final c = await repo.addSet(se);
      await repo.updateSet(a, const SetPatch(load: Load(50, LoadUnit.kg), reps: 10, rpe: 7));
      final b = await repo.duplicateSet(a);
      var order = sets((await repo.getSession(session))!);
      expect(order.map((x) => x.id), [a, b, c]);
      expect(order[1].load, const Load(50, LoadUnit.kg));
      expect(order[1].completed, isFalse);

      final removed = await repo.removeSet(b);
      expect(sets((await repo.getSession(session))!).map((x) => x.id), [a, c]);
      await repo.restoreSet(removed);
      order = sets((await repo.getSession(session))!);
      expect(order.map((x) => x.id), [a, b, c]);
      expect(order[1].rpe, 7);
    });

    test('completing and uncompleting a set', () async {
      final a = sets((await repo.getSession(session))!).single.id;
      await repo.completeSet(a, patch: const SetPatch(load: Load(60, LoadUnit.kg), reps: 8));
      expect(sets((await repo.getSession(session))!).single.completedAt, clock.now());
      await repo.uncompleteSet(a);
      final s = sets((await repo.getSession(session))!).single;
      expect(s.completed, isFalse);
      expect(s.load, const Load(60, LoadUnit.kg), reason: 'undoing completion keeps the values');
    });
  });

  group('exercises in a session', () {
    test('reorder, remove with undo, and supersets', () async {
      final s = await repo.startSession();
      final a = await repo.addExercise(s, 'wger:bench');
      final b = await repo.addExercise(s, 'wger:pulldown');
      final c = await repo.addExercise(s, 'wger:squat');
      Future<List<String>> order() async => [for (final e in (await repo.getSession(s))!.exercises) e.id];

      await repo.moveExercise(c, 0);
      expect(await order(), [c, a, b]);

      await repo.supersetWithNext(a);
      var ex = (await repo.getSession(s))!.exercises;
      expect(ex[1].supersetKey, isNotNull);
      expect(ex[1].supersetKey, ex[2].supersetKey);
      await repo.supersetWithNext(c);
      ex = (await repo.getSession(s))!.exercises;
      expect(ex.map((e) => e.supersetKey).toSet(), hasLength(1), reason: 'c joins the existing group');

      final removed = await repo.removeExercise(a);
      expect(await order(), [c, b]);
      await repo.restoreExercise(removed);
      expect(await order(), [c, a, b]);
      expect((await repo.getSession(s))!.exercises[1].sets, hasLength(1));

      await repo.leaveSuperset(c);
      await repo.leaveSuperset(a);
      ex = (await repo.getSession(s))!.exercises;
      expect(ex.every((e) => e.supersetKey == null), isTrue, reason: 'a group of one dissolves');
    });

    test('snapshots keep the name the exercise had when it was logged (D5)', () async {
      final s = await repo.startSession();
      await repo.addExercise(s, 'wger:chestpress', equipmentId: machineA);
      await (db.update(db.exercises)..where((t) => t.id.equals('wger:chestpress')))
          .write(const ExercisesCompanion(customName: Value('Renamed')));
      final e = (await repo.getSession(s))!.exercises.single;
      expect(e.exerciseName, 'Chest press');
      expect(e.equipmentName, 'Chest press A');
    });

    test('an exercise referenced by history cannot be deleted (FK RESTRICT)', () async {
      await logWorkout('wger:squat', sets: [(100, 5)]);
      await expectLater((db.delete(db.exercises)..where((t) => t.id.equals('wger:squat'))).go(), throwsA(anything));
    });
  });

  group('previous performance', () {
    test('uses the same machine first', () async {
      await logWorkout('wger:chestpress', equipmentId: machineA, sets: [(40, 12), (45, 10)]);
      await logWorkout('wger:chestpress', equipmentId: machineB, sets: [(70, 8)]);
      final prev = (await repo.previousPerformance('wger:chestpress', machineA))!;
      expect(prev.sameEquipment, isTrue);
      expect(prev.sets.map((s) => s.load!.value), [40, 45]);
    });

    test('falls back to another machine, labeled, when this one has no history', () async {
      await logWorkout('wger:chestpress', equipmentId: machineB, sets: [(70, 8)]);
      final prev = (await repo.previousPerformance('wger:chestpress', machineA))!;
      expect(prev.sameEquipment, isFalse);
      expect(prev.equipmentName, 'Chest press B');
    });

    test('treats "no machine" as its own key', () async {
      await logWorkout('wger:bench', sets: [(60, 8)]);
      await logWorkout('wger:bench', equipmentId: machineA, sets: [(80, 8)]);
      final prev = (await repo.previousPerformance('wger:bench', null))!;
      expect(prev.sameEquipment, isTrue);
      expect(prev.sets.single.load!.value, 60);
    });

    test('ignores deleted sessions, the active session and sets that were not ticked', () async {
      await logWorkout('wger:bench', sets: [(60, 8)]);
      final trashed = await logWorkout('wger:bench', sets: [(100, 1)]);
      await repo.moveToTrash(trashed);

      final s = await repo.startSession();
      final se = await repo.addExercise(s, 'wger:bench');
      final set = (await repo.getSession(s))!.exercises.single.sets.single.id;
      await repo.completeSet(set, patch: const SetPatch(load: Load(200, LoadUnit.kg), reps: 1));
      await repo.addSet(se);

      final prev = (await repo.previousPerformance('wger:bench', null, excludeSessionId: s))!;
      expect(prev.sets.single.load!.value, 60);
      expect(prev.sets.every((x) => x.completed), isTrue);
    });

    test('two sessions on the same day: the second compares with the first', () async {
      clock.current = DateTime(2026, 3, 5, 7);
      await logWorkout('wger:squat', sets: [(100, 5)]);
      clock.current = DateTime(2026, 3, 5, 18);
      await logWorkout('wger:squat', sets: [(80, 8)]);
      final prev = (await repo.previousPerformance('wger:squat', null))!;
      expect(prev.sets.single.load!.value, 80);
      expect(prev.startedAt.hour, 18);
    });

    test('editing an old workout compares it with the one before it', () async {
      clock.current = DateTime(2026, 3, 1, 9);
      await logWorkout('wger:squat', sets: [(90, 5)]);
      clock.current = DateTime(2026, 3, 8, 9);
      final middle = await logWorkout('wger:squat', sets: [(95, 5)]);
      clock.current = DateTime(2026, 3, 15, 9);
      await logWorkout('wger:squat', sets: [(100, 5)]);
      final session = (await repo.getSession(middle))!;
      final prev = (await repo.previousPerformance('wger:squat', null, before: session.startedAt, excludeSessionId: middle))!;
      expect(prev.sets.single.load!.value, 90);
    });

    test('a new entry gets as many sets, of the same types, as last time', () async {
      await logWorkout('wger:bench', firstType: SetType.warmup, sets: [(40, 10), (60, 8), (60, 8)]);
      final s = await repo.startSession();
      await repo.addExercise(s, 'wger:bench');
      final sets = (await repo.getSession(s))!.exercises.single.sets;
      expect(sets.map((x) => x.setType), [SetType.warmup, SetType.working, SetType.working]);
      expect(sets.every((x) => !x.hasValues), isTrue);
    });

    test('counterparts align by set type, so adding a warm-up does not shift comparisons', () async {
      await logWorkout('wger:bench', sets: [(60, 8), (62.5, 6)]);
      final s = await repo.startSession();
      final se = await repo.addExercise(s, 'wger:bench');
      final warm = await repo.addSet(se, type: SetType.warmup);
      await repo.moveExercise(se, 0);
      // Put the warm-up first by giving it the smallest key.
      final rows = (await repo.getSession(s))!.exercises.single.sets;
      await (db.update(db.workoutSets)..where((t) => t.id.equals(warm)))
          .write(WorkoutSetsCompanion(sortKey: Value('0${rows.first.sortKey}')));
      final today = (await repo.getSession(s))!.exercises.single.sets;
      final prev = (await repo.previousPerformance('wger:bench', null, excludeSessionId: s))!;
      expect(today.first.setType, SetType.warmup);
      expect(prev.counterpart(today, 0), isNull);
      expect(prev.counterpart(today, 1)!.load!.value, 60);
      expect(prev.counterpart(today, 2)!.load!.value, 62.5);
    });

    test('copy previous fills unticked sets and adds missing ones, never touching ticked sets', () async {
      await logWorkout('wger:bench', sets: [(60, 8), (60, 8), (60, 7)]);
      final s = await repo.startSession();
      final se = await repo.addExercise(s, 'wger:bench');
      final first = (await repo.getSession(s))!.exercises.single.sets.first.id;
      await repo.completeSet(first, patch: const SetPatch(load: Load(65, LoadUnit.kg), reps: 5));
      final extra = (await repo.getSession(s))!.exercises.single.sets;
      for (final x in extra.skip(1)) {
        await repo.removeSet(x.id);
      }
      final prev = (await repo.previousPerformance('wger:bench', null, excludeSessionId: s))!;
      await repo.copyPrevious(se, prev);
      final sets = (await repo.getSession(s))!.exercises.single.sets;
      expect(sets.map((x) => (x.load!.value, x.reps, x.completed)), [(65, 5, true), (60, 8, false), (60, 7, false)]);
    });
  });

  group('history and trash', () {
    test('history lists finished sessions newest first with volume from working sets', () async {
      await logWorkout('wger:bench', firstType: SetType.warmup, sets: [(40, 10), (60, 8), (60, 8)]);
      await logWorkout('wger:squat', sets: [(100, 5)]);
      final s = await repo.startSession(); // active: not in history
      await repo.addExercise(s, 'wger:bench');

      final history = await repo.watchHistory().first;
      expect(history, hasLength(2));
      expect(history.first.exerciseNames, ['Squat']);
      expect(history.last.volumeKg, 960, reason: 'warm-up excluded: 60×8 + 60×8');
      expect(history.last.completedSets, 3);
      expect(history.last.categoryIds, ['chest']);
    });

    test('trash, restore, and purge after 30 days', () async {
      final a = await logWorkout('wger:bench', sets: [(60, 8)]);
      final b = await logWorkout('wger:squat', sets: [(100, 5)]);
      await repo.moveToTrash(a);
      expect((await repo.watchHistory().first).map((x) => x.id), [b]);
      await repo.restoreFromTrash(a);
      expect(await repo.watchHistory().first, hasLength(2));

      await repo.moveToTrash(a);
      clock.advance(const Duration(days: 29));
      expect(await repo.purgeTrash(), 0);
      clock.advance(const Duration(days: 2));
      expect(await repo.purgeTrash(), 1);
      expect(await repo.getSession(a), isNull);
      expect(await db.select(db.workoutSets).get(), hasLength(1), reason: 'sets cascade with the session');
    });

    test('permanent delete only applies to trashed sessions', () async {
      final a = await logWorkout('wger:bench', sets: [(60, 8)]);
      await repo.deletePermanently(a);
      expect(await repo.getSession(a), isNotNull);
    });
  });
}
