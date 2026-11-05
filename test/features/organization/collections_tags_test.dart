import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/exercises/data/drift_exercise_repository.dart';
import 'package:setwise/features/exercises/domain/exercise.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';
import 'package:setwise/features/organization/data/drift_organization_repository.dart';
import 'package:setwise/features/organization/domain/organization.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/db.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late DriftOrganizationRepository repo;
  late DriftExerciseRepository exercises;

  setUp(() async {
    clock = testClock();
    db = await seededDb(clock: clock);
    repo = DriftOrganizationRepository(db, clock);
    exercises = DriftExerciseRepository(db, clock);
  });
  tearDown(() => db.close());

  group('collections', () {
    test('keep exercises in the order the user gives them', () async {
      final c = await repo.createCollection('  Machines I use ');
      await repo.addToCollection(c, 'wger:chestpress');
      await repo.addToCollection(c, 'wger:fly');
      await repo.addToCollection(c, 'wger:pulldown');
      await repo.addToCollection(c, 'wger:fly'); // already there: nothing changes
      expect(await repo.watchCollectionExerciseIds(c).first, ['wger:chestpress', 'wger:fly', 'wger:pulldown']);
      await repo.moveInCollection(c, 'wger:pulldown', 0);
      expect(await repo.watchCollectionExerciseIds(c).first, ['wger:pulldown', 'wger:chestpress', 'wger:fly']);
      await repo.removeFromCollection(c, 'wger:chestpress');
      expect(await repo.watchCollectionExerciseIds(c).first, ['wger:pulldown', 'wger:fly']);
      final summary = (await repo.watchCollections().first).single;
      expect(summary.name, 'Machines I use');
      expect(summary.count, 2);
    });

    test('are ordered, renamed and deleted without touching exercises', () async {
      final a = await repo.createCollection('A');
      final b = await repo.createCollection('B');
      await repo.addToCollection(a, 'wger:bench');
      await repo.moveCollection(b, 0);
      expect((await repo.watchCollections().first).map((c) => c.name), ['B', 'A']);
      await repo.renameCollection(a, 'Home');
      expect((await repo.watchCollection(a).first)!.name, 'Home');
      expect(await repo.watchCollectionsOf('wger:bench').first, {a});
      await repo.deleteCollection(a);
      expect(await repo.watchCollectionsOf('wger:bench').first, isEmpty);
      expect(await exercises.getExercise('wger:bench'), isNotNull);
    });

    test('counts leave out archived exercises', () async {
      final c = await repo.createCollection('A');
      await repo.addToCollection(c, 'wger:bench');
      await repo.addToCollection(c, 'wger:squat');
      await exercises.setArchived('wger:squat', archived: true);
      expect((await repo.watchCollection(c).first)!.count, 1);
    });
  });

  group('tags', () {
    test('names are unique ignoring case', () async {
      final home = await repo.createTag('Home');
      expect(await repo.createTag(' home '), home);
      final rehab = await repo.createTag('Rehab');
      await expectLater(repo.renameTag(rehab, 'HOME'), throwsA(isA<DuplicateTagName>()));
      await repo.renameTag(rehab, 'Shoulder rehab');
      expect((await repo.watchTags().first).map((t) => t.name), ['Home', 'Shoulder rehab']);
    });

    test('filter the library and count tagged exercises', () async {
      final home = await repo.createTag('Home');
      final rehab = await repo.createTag('Rehab');
      await repo.setTagged('wger:pullup', home, tagged: true);
      await repo.setTagged('wger:squat', home, tagged: true);
      await repo.setTagged('wger:squat', rehab, tagged: true);
      await repo.setTagged('wger:squat', rehab, tagged: true); // twice is fine

      Future<List<String>> ids(Set<String> tags) async =>
          [for (final e in await exercises.watchExercises(ExerciseQuery(tagIds: tags)).first) e.id];
      expect(await ids({home}), ['wger:pullup', 'wger:squat']);
      expect(await ids({rehab}), ['wger:squat']);
      expect(await ids({home, rehab}), ['wger:pullup', 'wger:squat'], reason: 'any of the tags');
      expect((await repo.watchTags().first).map((t) => t.count), [2, 1]);
      expect((await repo.watchTagsOf('wger:squat').first).map((t) => t.name), ['Home', 'Rehab']);

      await repo.setTagged('wger:squat', home, tagged: false);
      expect(await ids({home}), ['wger:pullup']);
      await repo.deleteTag(rehab);
      expect(await repo.watchTagsOf('wger:squat').first, isEmpty);
    });
  });

  group('library sort', () {
    Exercise ex(String id, String name) => Exercise(
          id: id,
          source: ExerciseSource.bundled,
          name: name,
          customName: null,
          categoryId: 'chest',
          equipmentKindId: null,
          trackingType: TrackingType.weightReps,
          primaryMuscleIds: const [],
          archived: false,
        );
    final list = [ex('a', 'Alpha'), ex('b', 'Bravo'), ex('c', 'Charlie'), ex('d', 'Delta')];
    final usage = [
      ExerciseUsage(exerciseId: 'c', lastUsedAt: DateTime(2026, 3, 1), sessionCount: 2),
      ExerciseUsage(exerciseId: 'b', lastUsedAt: DateTime(2026, 2, 1), sessionCount: 9),
      ExerciseUsage(exerciseId: 'd', lastUsedAt: DateTime(2026, 1, 1), sessionCount: 2),
    ];

    test('by name keeps the order as given', () {
      expect(sortExercises(list, ExerciseSort.name, usage).map((e) => e.id), ['a', 'b', 'c', 'd']);
    });

    test('recently used first, never-used last by name', () {
      expect(sortExercises(list, ExerciseSort.recent, usage).map((e) => e.id), ['c', 'b', 'd', 'a']);
    });

    test('most used first, ties by most recent', () {
      expect(sortExercises(list, ExerciseSort.frequent, usage).map((e) => e.id), ['b', 'c', 'd', 'a']);
    });

    test('all-time usage counts finished workouts only', () async {
      final workouts = DriftWorkoutRepository(db, clock);
      final s = await workouts.startSession();
      await workouts.addExercise(s, 'wger:bench');
      final set = (await workouts.getSession(s))!.exercises.single.sets.single;
      await workouts.completeSet(set.id, patch: const SetPatch(load: Load(100, LoadUnit.kg), reps: 5));
      expect(await repo.watchAllTimeUsage().first, isEmpty);
      await workouts.finishSession(s);
      final usage = await repo.watchAllTimeUsage().first;
      expect(usage.single.exerciseId, 'wger:bench');
      expect(usage.single.sessionCount, 1);
    });
  });
}
