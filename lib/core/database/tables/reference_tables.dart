// Drift's CHECK constraints reference the column being declared.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

/// Seeded from the bundled dataset (DATABASE.md, "Reference data").
@DataClassName('MuscleGroupRow')
class MuscleGroups extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get region => text().check(region.isIn(const ['upper', 'lower', 'core']))();
  TextColumn get sortKey => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('EquipmentKindRow')
class EquipmentKinds extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get defaultLoadMode =>
      text().check(defaultLoadMode.isIn(const ['external', 'bodyweight', 'none']))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  TextColumn get sortKey => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Dataset version and attribution text.
@DataClassName('DatasetMetaRow')
class DatasetMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Key/value settings, values stored as JSON (D9).
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
