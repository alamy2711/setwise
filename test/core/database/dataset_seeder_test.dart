import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/seed/dataset_seeder.dart';
import 'package:setwise/features/exercises/data/drift_exercise_repository.dart';
import 'package:setwise/features/exercises/domain/exercise.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';

import '../../helpers/db.dart';

void main() {
  test('seeds reference data and exercises with muscles, aliases and variations', () async {
    final db = await seededDb();
    expect(await db.select(db.exercises).get(), hasLength(8));
    final bench = await (db.select(db.exercises)..where((t) => t.id.equals('wger:incline'))).getSingle();
    expect(bench.variationOfId, 'wger:bench');
    expect(bench.licenseCode, 'CC-BY-SA 4');
    final muscles = await (db.select(db.exerciseMuscles)..where((t) => t.exerciseId.equals('wger:bench'))).get();
    expect({for (final m in muscles) m.muscleId: m.role}, {'chest': 'primary', 'triceps': 'secondary'});
    expect(await DatasetSeeder(db).storedVersion(), 'test-1');
    await db.close();
  });

  test('is idempotent: the same version is not written twice', () async {
    final db = await seededDb();
    expect(await DatasetSeeder(db).seedIfNeeded(fixtureDataset()), isFalse);
    expect(await db.select(db.exercises).get(), hasLength(8));
    await db.close();
  });

  test('an update keeps renames and user aliases, updates dataset fields, archives removed entries', () async {
    final clock = testClock();
    final db = await seededDb(clock: clock);
    final repo = DriftExerciseRepository(db, clock);
    final bench = (await repo.getExercise('wger:bench'))!;
    await repo.update(
      bench.id,
      const ExerciseDraft(
        name: 'Flat bench (rack 3)',
        categoryId: 'chest',
        equipmentKindId: 'barbell',
        trackingType: TrackingType.weightReps,
        aliases: ['BP'],
        defaultRestSeconds: 150,
      ),
    );

    final next = fixtureExercises()
      ..removeWhere((e) => e['key'] == 'wger:squat')
      ..firstWhere((e) => e['key'] == 'wger:bench')['name'] = 'Barbell bench press';
    expect(await DatasetSeeder(db, clock: clock).seedIfNeeded(fixtureDataset(version: 'test-2', exercises: next)), isTrue);

    final after = (await repo.getExercise('wger:bench'))!;
    expect(after.name, 'Barbell bench press');
    expect(after.customName, 'Flat bench (rack 3)');
    expect(after.defaultRestSeconds, 150);
    final results = await repo.watchExercises(const ExerciseQuery(text: 'bp')).first;
    expect(results.map((e) => e.id), contains('wger:bench'), reason: 'user alias survives the update');
    expect((await repo.getExercise('wger:squat'))!.archived, isTrue);
    await db.close();
  });

  test('the bundled dataset asset is valid and seeds completely', () async {
    final data = jsonDecode(File(datasetAssetPath).readAsStringSync()) as Map<String, Object?>;
    final db = memoryDb();
    await DatasetSeeder(db).seed(data);
    final count = (data['exercises']! as List).length;
    expect(count, greaterThan(500));
    expect(await db.select(db.exercises).get(), hasLength(count));
    await db.close();
  });
}
