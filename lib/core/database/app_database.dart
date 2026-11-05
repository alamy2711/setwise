import 'package:drift/drift.dart';

import 'tables/equipment_tables.dart';
import 'tables/exercise_tables.dart';
import 'tables/reference_tables.dart';
import 'tables/workout_tables.dart';

export 'tables/exercise_tables.dart' show trackingTypes;

part 'app_database.g.dart';

/// The single local store (D1). Every schema change bumps [schemaVersion] and goes through
/// `dart run drift_dev make-migrations`, which writes a schema dump and a migration test.
@DriftDatabase(
  tables: [
    MuscleGroups,
    EquipmentKinds,
    Categories,
    DatasetMeta,
    AppSettings,
    Exercises,
    ExerciseMuscles,
    ExerciseAliases,
    ExerciseFavorites,
    ExercisePins,
    Gyms,
    Equipment,
    ExerciseEquipment,
    WorkoutSessions,
    SessionExercises,
    WorkoutSets,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  static const int currentSchemaVersion = 1;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          // Step-by-step migrations are generated per version (drift_dev make-migrations) and
          // wired in here when schema version 2 exists.
          throw StateError('No migration from $from to $to');
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
