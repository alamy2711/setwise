import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/seed/dataset_seeder.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/workout/domain/workout.dart';

/// A fresh in-memory database with foreign keys on, like the app's.
AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // Closing streams synchronously keeps widget tests free of pending timers.
  return AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
}

/// A clock that starts at a fixed local time and moves only when told.
FakeClock testClock([DateTime? start]) => FakeClock(start ?? DateTime(2026, 3, 2, 18));

/// A small dataset in the bundled format (assets/dataset/exercises.json).
Map<String, Object?> fixtureDataset({
  String version = 'test-1',
  List<Map<String, Object?>>? exercises,
}) =>
    {
      'formatVersion': 1,
      'datasetVersion': version,
      'source': {'name': 'wger', 'url': 'https://wger.de', 'notice': 'Test notice'},
      'muscles': [
        {'id': 'chest', 'name': 'Chest', 'region': 'upper', 'sortKey': 'a0'},
        {'id': 'triceps', 'name': 'Triceps', 'region': 'upper', 'sortKey': 'a1'},
        {'id': 'lats', 'name': 'Lats', 'region': 'upper', 'sortKey': 'a2'},
        {'id': 'quadriceps', 'name': 'Quadriceps', 'region': 'lower', 'sortKey': 'a3'},
      ],
      'equipmentKinds': [
        {'id': 'barbell', 'name': 'Barbell', 'defaultLoadMode': 'external'},
        {'id': 'machine', 'name': 'Machine', 'defaultLoadMode': 'external'},
        {'id': 'cable', 'name': 'Cable', 'defaultLoadMode': 'external'},
        {'id': 'bodyweight', 'name': 'Bodyweight', 'defaultLoadMode': 'bodyweight'},
      ],
      'categories': [
        {'id': 'chest', 'name': 'Chest', 'sortKey': 'a0'},
        {'id': 'back', 'name': 'Back', 'sortKey': 'a1'},
        {'id': 'legs', 'name': 'Legs', 'sortKey': 'a2'},
      ],
      'exercises': exercises ?? fixtureExercises(),
    };

List<Map<String, Object?>> fixtureExercises() => [
      _ex('wger:bench', 'Bench press', 'chest', 'barbell', ['chest'], ['triceps'], aliases: ['Flat bench']),
      _ex('wger:incline', 'Incline bench press', 'chest', 'barbell', ['chest'], [], variationOf: 'wger:bench'),
      _ex('wger:chestpress', 'Chest press', 'chest', 'machine', ['chest'], ['triceps'], aliases: ['Pec press']),
      _ex('wger:fly', 'Pec deck', 'chest', 'machine', ['chest'], [], aliases: ['Butterfly', 'Chest fly']),
      _ex('wger:pulldown', 'Lat pulldown', 'back', 'cable', ['lats'], []),
      _ex('wger:pullup', 'Pull-up', 'back', 'bodyweight', ['lats'], [], tracking: 'bodyweight_reps'),
      _ex('wger:squat', 'Squat', 'legs', 'barbell', ['quadriceps'], []),
      _ex('wger:crepe', 'Élévation crêpe', 'legs', null, [], []),
    ];

Map<String, Object?> _ex(
  String key,
  String name,
  String category,
  String? kind,
  List<String> primary,
  List<String> secondary, {
  List<String> aliases = const [],
  String tracking = 'weight_reps',
  String? variationOf,
}) =>
    {
      'key': key,
      'name': name,
      'category': category,
      'equipmentKind': kind,
      'trackingType': tracking,
      'primaryMuscles': primary,
      'secondaryMuscles': secondary,
      'aliases': aliases,
      'instructions': ['Step one.', 'Step two.'],
      'license': 'CC-BY-SA 4',
      'licenseAuthor': 'wger.de',
      'variationOf': variationOf,
    };

/// An in-memory database seeded with [fixtureDataset].
Future<AppDatabase> seededDb({Clock? clock}) async {
  final db = memoryDb();
  await DatasetSeeder(db, clock: clock ?? testClock()).seed(fixtureDataset());
  return db;
}

/// 100 kg × 5, a typical logged set for tests.
class SetPatchFixture {
  const SetPatchFixture();

  SetPatch get patch => const SetPatch(load: Load(100, LoadUnit.kg), reps: 5);
}
