import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/change_signals.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/equipment/data/drift_equipment_repository.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';
import 'package:setwise/features/exercises/data/drift_exercise_repository.dart';
import 'package:setwise/features/exercises/domain/exercise.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';
import 'package:setwise/features/templates/data/drift_template_repository.dart';
import 'package:setwise/features/templates/domain/template.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/db.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late DriftTemplateRepository repo;
  late DriftWorkoutRepository workouts;
  late String machine;

  setUp(() async {
    clock = testClock();
    db = await seededDb(clock: clock);
    repo = DriftTemplateRepository(db, clock);
    workouts = DriftWorkoutRepository(db, clock);
    machine = await DriftEquipmentRepository(db, clock)
        .createEquipment(const EquipmentDraft(name: 'Chest press A', equipmentKindId: 'machine'));
  });
  tearDown(() => db.close());

  /// "Push": bench (3 sets) superset with pec deck (2 sets), then chest press on [machine].
  Future<String> pushTemplate() async {
    final t = await repo.createTemplate(name: 'Push');
    final bench = await repo.addExercise(t, 'wger:bench');
    final fly = await repo.addExercise(t, 'wger:fly', sets: 2);
    await repo.addExercise(t, 'wger:chestpress', equipmentId: machine, sets: 1);
    await repo.supersetWithNext(bench);
    await repo.setExerciseRest(fly, 60);
    await repo.setExerciseNotes(bench, 'Pause on the chest');
    return t;
  }

  group('templates', () {
    test('keeps exercises, sets, supersets and rest in order', () async {
      final t = (await repo.getTemplate(await pushTemplate()))!;
      expect(t.exercises.map((e) => e.exerciseName), ['Bench press', 'Pec deck', 'Chest press']);
      expect(t.exercises.map((e) => e.sets.length), [3, 2, 1]);
      expect(t.exercises[0].supersetKey, isNotNull);
      expect(t.exercises[0].supersetKey, t.exercises[1].supersetKey);
      expect(t.exercises[2].supersetKey, isNull);
      expect(t.exercises[1].restSeconds, 60);
      expect(t.exercises[2].equipmentName, 'Chest press A');
      expect(t.setCount, 6);
    });

    test('shows renamed exercises by their new name (a plan, not history)', () async {
      final id = await pushTemplate();
      await DriftExerciseRepository(db, clock).update(
        'wger:bench',
        const ExerciseDraft(name: 'Flat bench', categoryId: 'chest', equipmentKindId: 'barbell', trackingType: TrackingType.weightReps),
      );
      expect((await repo.getTemplate(id))!.exercises.first.exerciseName, 'Flat bench');
    });

    test('a new set repeats the targets of the one above', () async {
      final t = await repo.createTemplate(name: 'A');
      final e = await repo.addExercise(t, 'wger:bench', sets: 1);
      final first = (await repo.getTemplate(t))!.exercises.single.sets.single;
      await repo.updateSet(first.id, const TemplateSetPatch(targetLoad: Load(60, LoadUnit.kg), targetReps: 8));
      await repo.addSet(e);
      final sets = (await repo.getTemplate(t))!.exercises.single.sets;
      expect(sets.map((s) => s.targetReps), [8, 8]);
      expect(sets.last.targetLoad, const Load(60, LoadUnit.kg));
    });

    test('removing a superset partner leaves no superset of one', () async {
      final id = await pushTemplate();
      final t = (await repo.getTemplate(id))!;
      await repo.removeExercise(t.exercises[1].id);
      final after = (await repo.getTemplate(id))!;
      expect(after.exercises.map((e) => e.supersetKey), everyElement(isNull));
    });

    test('moving reorders without renumbering', () async {
      final id = await pushTemplate();
      final t = (await repo.getTemplate(id))!;
      await repo.moveExercise(t.exercises[2].id, 0);
      expect((await repo.getTemplate(id))!.exercises.map((e) => e.exerciseName), ['Chest press', 'Bench press', 'Pec deck']);
    });

    test('duplicating copies everything and gets its own supersets', () async {
      final id = await pushTemplate();
      final copyId = await repo.duplicate(id, name: 'Push (copy)');
      final a = (await repo.getTemplate(id))!;
      final b = (await repo.getTemplate(copyId))!;
      expect(b.name, 'Push (copy)');
      expect(b.exercises.map((e) => e.exerciseName), a.exercises.map((e) => e.exerciseName));
      expect(b.setCount, a.setCount);
      expect(b.exercises.first.supersetKey, isNot(a.exercises.first.supersetKey));
      final list = await repo.watchTemplates().first;
      expect(list.map((t) => t.name), ['Push', 'Push (copy)'], reason: 'the copy sits right after the original');
    });

    test('folders: deleting one keeps its templates, outside any folder', () async {
      final legs = await repo.createFolder('Legs');
      final upper = await repo.createFolder('Upper');
      final a = await repo.createTemplate(name: 'Squat day', folderId: legs);
      await repo.createTemplate(name: 'Bench day', folderId: upper);
      await repo.createTemplate(name: 'Loose');
      expect((await repo.watchTemplates().first).map((t) => t.name), ['Loose', 'Squat day', 'Bench day']);
      await repo.moveFolder(upper, 0);
      expect((await repo.watchTemplates().first).map((t) => t.name), ['Loose', 'Bench day', 'Squat day']);

      await repo.deleteFolder(legs);
      expect((await repo.watchFolders().first).map((f) => f.name), ['Upper']);
      final moved = (await repo.getTemplate(a))!;
      expect(moved.folderId, isNull);
      expect((await repo.watchTemplates().first).map((t) => t.name), ['Loose', 'Squat day', 'Bench day']);
    });

    test('archived templates are hidden unless asked for', () async {
      final id = await repo.createTemplate(name: 'Old');
      await repo.setArchived(id, archived: true);
      expect(await repo.watchTemplates().first, isEmpty);
      expect((await repo.watchTemplates(includeArchived: true).first).single.archived, isTrue);
    });

    test('watching a template follows its edits while a workout is watched too', () async {
      // Drift shares streams by SQL text: a template stream must not ride on the workout one.
      final active = workouts.watchActive().listen((_) {});
      addTearDown(active.cancel);
      final id = await repo.createTemplate(name: 'Push');
      final seen = <int>[];
      final sub = repo.watchTemplate(id).listen((t) => seen.add(t!.exercises.length));
      addTearDown(sub.cancel);
      await pumpEventQueue();
      await repo.addExercise(id, 'wger:bench');
      await pumpEventQueue();
      await repo.addExercise(id, 'wger:squat');
      await pumpEventQueue();
      expect(seen.last, 2);
      expect(seen, containsAllInOrder([0, 1, 2]));
    });
  });

  group('starting a workout from a template', () {
    test('copies exercises, machines, set types, supersets, rest and notes', () async {
      final id = await pushTemplate();
      final t = (await repo.getTemplate(id))!;
      await repo.updateSet(t.exercises[0].sets[0].id, const TemplateSetPatch(setType: SetType.warmup));
      final sessionId = await repo.startWorkout(id);

      final s = (await workouts.getSession(sessionId))!;
      expect(s.isActive, isTrue);
      expect(s.title, 'Push');
      expect(s.exercises.map((e) => e.exerciseName), ['Bench press', 'Pec deck', 'Chest press']);
      expect(s.exercises[0].sets.map((x) => x.setType), [SetType.warmup, SetType.working, SetType.working]);
      expect(s.exercises[0].supersetKey, isNotNull);
      expect(s.exercises[0].supersetKey, s.exercises[1].supersetKey);
      expect(s.exercises[0].supersetKey, isNot(t.exercises[0].supersetKey), reason: 'its own group key');
      expect(s.exercises[1].restSeconds, 60);
      expect(s.exercises[0].notes, 'Pause on the chest');
      expect(s.exercises[2].equipmentId, machine);
      expect(s.exercises[2].equipmentName, 'Chest press A');
      expect(s.completedSets, 0);
      final row = await (db.select(db.workoutSessions)..where((x) => x.id.equals(sessionId))).getSingle();
      expect(row.templateId, id);
    });

    test('targets become entered values that still need a tick; empty sets stay empty', () async {
      final t = await repo.createTemplate(name: 'A');
      await repo.addExercise(t, 'wger:bench', sets: 2);
      final sets = (await repo.getTemplate(t))!.exercises.single.sets;
      await repo.updateSet(sets[0].id, const TemplateSetPatch(targetLoad: Load(135, LoadUnit.lb), targetReps: 5));
      final s = (await workouts.getSession(await repo.startWorkout(t)))!;
      final logged = s.exercises.single.sets;
      expect(logged[0].load, const Load(135, LoadUnit.lb));
      expect(logged[0].reps, 5);
      expect(logged[0].completed, isFalse);
      expect(logged[1].hasValues, isFalse, reason: 'filled from last time while logging');
    });

    test('never starts a second workout (D12)', () async {
      final id = await pushTemplate();
      final active = await workouts.startSession();
      await expectLater(repo.startWorkout(id), throwsA(isA<ActiveSessionExists>().having((e) => e.sessionId, 'id', active)));
      expect(await db.select(db.workoutSessions).get(), hasLength(1));
    });

    test('what happens in the workout never changes the template', () async {
      final id = await pushTemplate();
      final before = (await repo.getTemplate(id))!;
      final s = (await workouts.getSession(await repo.startWorkout(id)))!;
      await workouts.completeSet(s.exercises[0].sets[0].id, patch: const SetPatch(load: Load(100, LoadUnit.kg), reps: 5));
      await workouts.removeExercise(s.exercises[2].id);
      await workouts.addExercise(s.id, 'wger:squat');
      await workouts.finishSession(s.id);
      final after = (await repo.getTemplate(id))!;
      expect(after.exercises.map((e) => e.exerciseId), before.exercises.map((e) => e.exerciseId));
      expect(after.exercises.first.sets.map((x) => x.targetLoad), everyElement(isNull));
    });

    test('counts uses and the last one, ignoring trashed workouts', () async {
      final id = await pushTemplate();
      final first = await repo.startWorkout(id);
      await workouts.completeSet((await workouts.getSession(first))!.exercises.first.sets.first.id,
          patch: const SetPatch(load: Load(100, LoadUnit.kg), reps: 5));
      await workouts.finishSession(first);
      clock.advance(const Duration(days: 2));
      final second = await repo.startWorkout(id);
      await workouts.completeSet((await workouts.getSession(second))!.exercises.first.sets.first.id,
          patch: const SetPatch(load: Load(100, LoadUnit.kg), reps: 5));
      await workouts.finishSession(second);
      var summary = (await repo.watchTemplates().first).single;
      expect(summary.timesUsed, 2);
      expect(summary.lastUsedAt, clock.now());
      await workouts.moveToTrash(second);
      summary = (await repo.watchTemplates().first).single;
      expect(summary.timesUsed, 1);
    });

    test('deleting a template keeps its workouts and only clears the link', () async {
      final id = await pushTemplate();
      final s = await repo.startWorkout(id);
      await workouts.completeSet((await workouts.getSession(s))!.exercises.first.sets.first.id,
          patch: const SetPatch(load: Load(100, LoadUnit.kg), reps: 5));
      await workouts.finishSession(s);
      final version = await watchFinishedWorkoutsVersion(db).first;
      await repo.deleteTemplate(id);
      expect(await repo.getTemplate(id), isNull);
      final row = await (db.select(db.workoutSessions)..where((x) => x.id.equals(s))).getSingle();
      expect(row.templateId, isNull);
      expect((await workouts.getSession(s))!.completedSets, 1);
      expect(await watchFinishedWorkoutsVersion(db).first, version, reason: 'nothing a workout shows changed');
    });
  });

  group('saving a workout as a template', () {
    Future<String> loggedWorkout() async {
      final s = await workouts.startSession();
      final bench = await workouts.addExercise(s, 'wger:bench');
      final fly = await workouts.addExercise(s, 'wger:fly', equipmentId: machine);
      await workouts.supersetWithNext(bench);
      await workouts.setExerciseRest(fly, 75);
      await workouts.setExerciseNotes(bench, 'Shoulder felt tight today');
      final session = (await workouts.getSession(s))!;
      await workouts.updateSet(session.exercises[0].sets[0].id, const SetPatch(setType: SetType.warmup));
      await workouts.completeSet(session.exercises[0].sets[0].id, patch: const SetPatch(load: Load(60, LoadUnit.kg), reps: 8));
      await workouts.addSet(bench);
      await workouts.completeSet(session.exercises[1].sets[0].id, patch: const SetPatch(load: Load(40, LoadUnit.kg), reps: 12));
      return s;
    }

    test('copies exercises, machines, set types, supersets and rest, without values', () async {
      final s = await loggedWorkout();
      final t = (await repo.getTemplate(await repo.saveSessionAsTemplate(s, name: 'Chest')))!;
      expect(t.name, 'Chest');
      expect(t.exercises.map((e) => e.exerciseId), ['wger:bench', 'wger:fly']);
      expect(t.exercises[0].sets.map((x) => x.setType), [SetType.warmup, SetType.working]);
      expect(t.exercises[0].supersetKey, isNotNull);
      expect(t.exercises[0].supersetKey, t.exercises[1].supersetKey);
      expect(t.exercises[1].equipmentId, machine);
      expect(t.exercises[1].restSeconds, 75);
      expect(t.exercises[0].notes, isNull, reason: "today's notes stay with today");
      expect(t.exercises.expand((e) => e.sets).where((x) => x.hasTargets), isEmpty);
    });

    test("with includeValues, today's values become targets", () async {
      final s = await loggedWorkout();
      final t = (await repo.getTemplate(await repo.saveSessionAsTemplate(s, name: 'Chest', includeValues: true)))!;
      expect(t.exercises[0].sets[0].targetLoad, const Load(60, LoadUnit.kg));
      expect(t.exercises[0].sets[0].targetReps, 8);
      expect(t.exercises[0].sets[1].hasTargets, isFalse);
    });
  });

  test('an exercise in a template cannot be deleted, only archived', () async {
    final exercises = DriftExerciseRepository(db, clock);
    final custom = await exercises.createCustom(const ExerciseDraft(
      name: 'Landmine press',
      categoryId: 'chest',
      equipmentKindId: 'barbell',
      trackingType: TrackingType.weightReps,
    ));
    final t = await repo.createTemplate(name: 'A');
    await repo.addExercise(t, custom);
    expect(await exercises.deleteIfUnused(custom), isFalse);
    expect(await exercises.getExercise(custom), isNotNull);
  });
}
