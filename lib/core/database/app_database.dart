import 'package:drift/drift.dart';

import 'seed/builtin_rows.dart';
import 'tables/equipment_tables.dart';
import 'tables/exercise_tables.dart';
import 'tables/personal_tables.dart';
import 'tables/reference_tables.dart';
import 'tables/template_tables.dart';
import 'tables/workout_tables.dart';

export 'tables/exercise_tables.dart' show trackingTypes;

import 'app_database.steps.dart';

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
    // Schema v2 (Phase 4). Parents before children: backup restore inserts in this order.
    TemplateFolders,
    WorkoutTemplates,
    TemplateExercises,
    TemplateSets,
    Collections,
    CollectionItems,
    Tags,
    ExerciseTags,
    MeasurementTypes,
    BodyMeasurements,
    ProgressPhotos,
    DailyCheckins,
    SorenessEntries,
    Notes,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  static const int currentSchemaVersion = 2;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await ensureBuiltinRows(this, nowMs: DateTime.now().millisecondsSinceEpoch);
        },
        // Generated steps (drift_dev make-migrations). Each one only adds tables and indexes, so
        // no existing row is rewritten.
        onUpgrade: stepByStep(
          from1To2: (m, schema) async {
            for (final table in [
              schema.templateFolders,
              schema.workoutTemplates,
              schema.templateExercises,
              schema.templateSets,
              schema.collections,
              schema.collectionItems,
              schema.tags,
              schema.exerciseTags,
              schema.measurementTypes,
              schema.bodyMeasurements,
              schema.progressPhotos,
              schema.dailyCheckins,
              schema.sorenessEntries,
              schema.notes,
            ]) {
              await m.createTable(table);
            }
            for (final index in [
              schema.workoutSessionsTemplate,
              schema.workoutTemplatesFolderOrder,
              schema.templateExercisesOrder,
              schema.templateExercisesExercise,
              schema.templateSetsOrder,
              schema.collectionItemsExercise,
              schema.tagsName,
              schema.exerciseTagsTag,
              schema.bodyMeasurementsTypeTime,
              schema.progressPhotosTaken,
              schema.notesRef,
            ]) {
              await m.createIndex(index);
            }
            await ensureBuiltinRows(this, nowMs: DateTime.now().millisecondsSinceEpoch);
          },
        ),
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
