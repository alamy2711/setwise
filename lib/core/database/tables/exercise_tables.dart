// Drift's CHECK constraints reference the column being declared.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'reference_tables.dart';

const trackingTypes = [
  'weight_reps',
  'bodyweight_reps',
  'weighted_bodyweight',
  'assisted_bodyweight',
  'reps_only',
  'duration',
  'weight_duration',
  'distance_duration',
];

@DataClassName('ExerciseRow')
@TableIndex(name: 'exercises_search', columns: {#searchText})
@TableIndex(name: 'exercises_category', columns: {#categoryId})
class Exercises extends Table {
  TextColumn get id => text()();
  TextColumn get source => text().check(source.isIn(const ['bundled', 'custom']))();
  TextColumn get sourceKey => text().nullable().unique()();
  TextColumn get name => text()();
  TextColumn get customName => text().nullable()();

  /// Normalized name, custom name and aliases (see `normalizeForSearch`), kept in sync by the
  /// repository and the seeder. Search runs `LIKE` against this one column.
  TextColumn get searchText => text().withDefault(const Constant(''))();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get equipmentKindId => text().nullable().references(EquipmentKinds, #id)();
  TextColumn get trackingType => text().check(trackingType.isIn(trackingTypes))();
  TextColumn get mechanic => text().nullable()();
  TextColumn get force => text().nullable()();
  TextColumn get level => text().nullable()();

  /// JSON array of steps.
  TextColumn get instructions => text().nullable()();
  TextColumn get mediaKey => text().nullable()();
  TextColumn get licenseCode => text().nullable()();
  TextColumn get licenseAuthor => text().nullable()();
  TextColumn get variationOfId =>
      text().nullable().references(Exercises, #id, onDelete: KeyAction.setNull)();
  IntColumn get defaultRestSeconds => integer().nullable()();
  IntColumn get archivedAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ExerciseMuscleRow')
class ExerciseMuscles extends Table {
  TextColumn get exerciseId => text().references(Exercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get muscleId => text().references(MuscleGroups, #id)();
  TextColumn get role => text().check(role.isIn(const ['primary', 'secondary']))();

  @override
  Set<Column> get primaryKey => {exerciseId, muscleId};
}

@DataClassName('ExerciseAliasRow')
@TableIndex(name: 'exercise_aliases_exercise', columns: {#exerciseId})
class ExerciseAliases extends Table {
  TextColumn get id => text()();
  TextColumn get exerciseId => text().references(Exercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get alias => text()();

  /// True for aliases the user added; dataset updates never remove those.
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ExerciseFavoriteRow')
class ExerciseFavorites extends Table {
  TextColumn get exerciseId => text().references(Exercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {exerciseId};
}

@DataClassName('ExercisePinRow')
class ExercisePins extends Table {
  TextColumn get exerciseId => text().references(Exercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get sortKey => text()();

  @override
  Set<Column> get primaryKey => {exerciseId};
}
