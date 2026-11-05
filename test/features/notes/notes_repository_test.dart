import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/equipment/data/drift_equipment_repository.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';
import 'package:setwise/features/exercises/data/drift_exercise_repository.dart';
import 'package:setwise/features/exercises/domain/exercise.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';
import 'package:setwise/features/notes/data/drift_notes_repository.dart';
import 'package:setwise/features/notes/domain/note.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/db.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late DriftNotesRepository repo;
  late String machine;

  setUp(() async {
    clock = testClock();
    db = await seededDb(clock: clock);
    repo = DriftNotesRepository(db, clock);
    machine = await DriftEquipmentRepository(db, clock)
        .createEquipment(const EquipmentDraft(name: 'Chest press A', equipmentKindId: 'machine'));
  });
  tearDown(() => db.close());

  test('lists pinned notes first, then newest first, with what they are about', () async {
    await repo.addNote(NoteKind.general, body: 'Deload every 6th week');
    clock.advance(const Duration(minutes: 1));
    await repo.addNote(NoteKind.exercise, refId: 'wger:bench', body: '  Elbows at 45°  ');
    clock.advance(const Duration(minutes: 1));
    final pinned = await repo.addNote(NoteKind.equipment, refId: machine, body: 'Handles stick', pinned: true);

    final all = await repo.watchNotes().first;
    expect(all.map((n) => n.body), ['Handles stick', 'Elbows at 45°', 'Deload every 6th week']);
    expect(all.map((n) => n.refName), ['Chest press A', 'Bench press', null]);
    expect(all.first.id, pinned);
    expect((await repo.watchNotes(kind: NoteKind.exercise).first).single.refId, 'wger:bench');
    expect((await repo.watchNotes(refId: machine).first).single.kind, NoteKind.equipment);
  });

  test('a general note has no reference, the others need one', () async {
    await expectLater(repo.addNote(NoteKind.general, refId: 'x', body: 'a'), throwsArgumentError);
    await expectLater(repo.addNote(NoteKind.exercise, body: 'a'), throwsArgumentError);
  });

  test('pinned exercise and machine notes show while logging that pair only', () async {
    await repo.addNote(NoteKind.exercise, refId: 'wger:chestpress', body: 'Seat high', pinned: true);
    await repo.addNote(NoteKind.exercise, refId: 'wger:chestpress', body: 'Not pinned');
    await repo.addNote(NoteKind.equipment, refId: machine, body: 'Left handle loose', pinned: true);
    await repo.addNote(NoteKind.exercise, refId: 'wger:bench', body: 'Other exercise', pinned: true);

    expect((await repo.watchPinnedForLogging('wger:chestpress', machine).first).map((n) => n.body),
        unorderedEquals(['Seat high', 'Left handle loose']));
    expect((await repo.watchPinnedForLogging('wger:chestpress', null).first).map((n) => n.body), ['Seat high']);
  });

  test('edit, pin, delete and undo', () async {
    final id = await repo.addNote(NoteKind.general, body: 'First');
    await repo.updateNote(id, body: 'Edited', pinned: true);
    var note = (await repo.watchNotes().first).single;
    expect(note.body, 'Edited');
    expect(note.pinned, isTrue);
    final deleted = await repo.deleteNote(id);
    expect(await repo.watchNotes().first, isEmpty);
    await repo.restoreNote(deleted);
    note = (await repo.watchNotes().first).single;
    expect(note.id, id);
    expect(note.createdAt, deleted.createdAt);
  });

  test('deleting a custom exercise deletes its notes in the same go', () async {
    final exercises = DriftExerciseRepository(db, clock);
    final custom = await exercises.createCustom(const ExerciseDraft(
      name: 'Landmine press',
      categoryId: 'chest',
      equipmentKindId: 'barbell',
      trackingType: TrackingType.weightReps,
    ));
    await repo.addNote(NoteKind.exercise, refId: custom, body: 'Stand staggered');
    expect(await exercises.deleteIfUnused(custom), isTrue);
    expect(await repo.watchNotes().first, isEmpty);
  });

  test('the notebook reads finished workouts that have notes', () async {
    final workouts = DriftWorkoutRepository(db, clock);
    final s = await workouts.startSession(title: 'Heavy day');
    await workouts.addExercise(s, 'wger:bench');
    final set = (await workouts.getSession(s))!.exercises.single.sets.single;
    await workouts.completeSet(set.id, patch: const SetPatch(load: Load(100, LoadUnit.kg), reps: 5));
    await workouts.updateSessionInfo(s, notes: 'Slept badly, still hit it');
    expect(await repo.watchSessionNotes().first, isEmpty, reason: 'still in progress');
    await workouts.finishSession(s);
    final notes = await repo.watchSessionNotes().first;
    expect(notes.single.notes, 'Slept badly, still hit it');
    expect(notes.single.title, 'Heavy day');
    expect(notes.single.categoryIds, ['chest']);
  });
}
