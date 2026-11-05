// Drift's CHECK constraints reference the column being declared.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'equipment_tables.dart';
import 'exercise_tables.dart';

/// Templates (schema v2, Phase 4). A template is a plan: starting a workout copies it, and nothing
/// that happens in the workout writes back (D15).
@DataClassName('TemplateFolderRow')
class TemplateFolders extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get sortKey => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('WorkoutTemplateRow')
@TableIndex(name: 'workout_templates_folder_order', columns: {#folderId, #sortKey})
class WorkoutTemplates extends Table {
  TextColumn get id => text()();

  /// Null means "not in a folder". Deleting a folder keeps its templates.
  TextColumn get folderId => text().nullable().references(TemplateFolders, #id, onDelete: KeyAction.setNull)();
  TextColumn get name => text()();
  TextColumn get notes => text().nullable()();
  TextColumn get sortKey => text()();
  IntColumn get archivedAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TemplateExerciseRow')
@TableIndex(name: 'template_exercises_order', columns: {#templateId, #sortKey})
@TableIndex(name: 'template_exercises_exercise', columns: {#exerciseId})
class TemplateExercises extends Table {
  TextColumn get id => text()();
  TextColumn get templateId => text().references(WorkoutTemplates, #id, onDelete: KeyAction.cascade)();

  /// RESTRICT, like history: an exercise a template uses is archived, not deleted.
  TextColumn get exerciseId => text().references(Exercises, #id, onDelete: KeyAction.restrict)();
  TextColumn get equipmentId => text().nullable().references(Equipment, #id, onDelete: KeyAction.setNull)();
  TextColumn get sortKey => text()();
  TextColumn get supersetKey => text().nullable()();
  IntColumn get restSeconds => integer().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A planned set. Targets are optional: a set with none is filled from last time while logging.
@DataClassName('TemplateSetRow')
@TableIndex(name: 'template_sets_order', columns: {#templateExerciseId, #sortKey})
class TemplateSets extends Table {
  TextColumn get id => text()();
  TextColumn get templateExerciseId => text().references(TemplateExercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get sortKey => text()();
  TextColumn get setType => text().check(setType.isIn(const ['warmup', 'working', 'drop', 'failure', 'backoff']))();
  RealColumn get targetLoadValue => real().nullable()();
  TextColumn get targetLoadUnit => text().nullable().check(targetLoadUnit.isIn(const ['kg', 'lb', 'level']))();
  IntColumn get targetReps => integer().nullable().check(targetReps.isBiggerOrEqualValue(0))();
  IntColumn get targetDurationMs => integer().nullable().check(targetDurationMs.isBiggerOrEqualValue(0))();
  RealColumn get targetDistanceM => real().nullable().check(targetDistanceM.isBiggerOrEqualValue(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
