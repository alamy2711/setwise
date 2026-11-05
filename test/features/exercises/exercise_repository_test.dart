import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/features/exercises/data/drift_exercise_repository.dart';
import 'package:setwise/features/exercises/domain/exercise.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';

import '../../helpers/db.dart';

void main() {
  late AppDatabase db;
  late DriftExerciseRepository repo;

  setUp(() async {
    final clock = testClock();
    db = await seededDb(clock: clock);
    repo = DriftExerciseRepository(db, clock);
  });
  tearDown(() => db.close());

  Future<List<String>> search(String text, {ExerciseQuery? q}) async =>
      [for (final e in await repo.watchExercises((q ?? const ExerciseQuery()).copyWith(text: text)).first) e.id];

  group('search', () {
    test('matches aliases, so "butterfly" finds the pec deck', () async {
      expect(await search('butterfly'), ['wger:fly']);
      expect(await search('chest fly'), ['wger:fly']);
    });

    test('folds accents and punctuation', () async {
      expect(await search('elevation crepe'), ['wger:crepe']);
      expect(await search('pull up'), ['wger:pullup']);
    });

    test('ranks name prefix before substring matches', () async {
      expect(await search('bench'), ['wger:bench', 'wger:incline']);
    });

    test('punctuation-only queries act like an empty query, never as LIKE wildcards', () async {
      final all = await search('');
      expect(await search('%'), unorderedEquals(all));
      expect(await search('_ %'), unorderedEquals(all));
      expect(await search('bench%'), ['wger:bench', 'wger:incline']);
    });
  });

  group('filters', () {
    test('by muscle includes secondary muscles', () async {
      final ids = await search('', q: const ExerciseQuery(muscleIds: {'triceps'}));
      expect(ids, unorderedEquals(['wger:bench', 'wger:chestpress']));
    });

    test('by category and equipment combine', () async {
      final ids = await search('', q: const ExerciseQuery(categoryIds: {'chest'}, equipmentKindIds: {'machine'}));
      expect(ids, unorderedEquals(['wger:chestpress', 'wger:fly']));
    });

    test('archived exercises are hidden unless asked for', () async {
      await repo.setArchived('wger:squat', archived: true);
      expect(await search('squat'), isEmpty);
      expect(await search('squat', q: const ExerciseQuery(includeArchived: true)), ['wger:squat']);
    });
  });

  group('custom exercises', () {
    const draft = ExerciseDraft(
      name: '  Hammer strength row ',
      categoryId: 'back',
      equipmentKindId: 'machine',
      trackingType: TrackingType.weightReps,
      primaryMuscleIds: ['lats'],
      aliases: ['HS row'],
      variationOfId: 'wger:pulldown',
    );

    test('create, find by alias, and edit', () async {
      final id = await repo.createCustom(draft);
      final detail = (await repo.watchDetail(id).first)!;
      expect(detail.exercise.name, 'Hammer strength row');
      expect(detail.exercise.source, ExerciseSource.custom);
      expect(detail.variationOf!.id, 'wger:pulldown');
      expect(await search('hs row'), [id]);
      expect(detail.userAliases, ['HS row']);

      await repo.update(
        id,
        const ExerciseDraft(name: 'HS row', categoryId: 'back', equipmentKindId: 'machine', trackingType: TrackingType.weightReps),
      );
      expect((await repo.getExercise(id))!.name, 'HS row');
      expect(await search('hammer'), isEmpty);
    });

    test('a custom exercise with history cannot be deleted, only archived', () async {
      final id = await repo.createCustom(draft);
      final workouts = DriftWorkoutRepository(db, testClock());
      final session = await workouts.startSession();
      await workouts.addExercise(session, id);
      expect(await repo.deleteIfUnused(id), isFalse);
      expect(await repo.getExercise(id), isNotNull);
    });

    test('an unused custom exercise is deleted; bundled ones never are', () async {
      final id = await repo.createCustom(draft);
      expect(await repo.deleteIfUnused(id), isTrue);
      expect(await repo.getExercise(id), isNull);
      expect(await repo.deleteIfUnused('wger:bench'), isFalse);
    });
  });

  test('variations are listed on the parent', () async {
    final detail = (await repo.watchDetail('wger:bench').first)!;
    expect(detail.variations.map((e) => e.id), ['wger:incline']);
    expect(detail.aliases, ['Flat bench']);
    expect(detail.userAliases, isEmpty, reason: 'dataset aliases are not the user\'s');
    expect(detail.instructions, ['Step one.', 'Step two.']);
  });
}
