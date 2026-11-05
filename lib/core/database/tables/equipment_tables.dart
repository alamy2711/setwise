// Drift's CHECK constraints reference the column being declared.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'exercise_tables.dart';
import 'reference_tables.dart';

@DataClassName('GymRow')
class Gyms extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get notes => text().nullable()();
  IntColumn get archivedAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A specific machine or implement ("Chest press — Machine A").
@DataClassName('EquipmentRow')
class Equipment extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get equipmentKindId => text().references(EquipmentKinds, #id)();
  TextColumn get brand => text().nullable()();
  TextColumn get model => text().nullable()();
  TextColumn get gymId => text().nullable().references(Gyms, #id, onDelete: KeyAction.setNull)();

  /// Null means "use the default unit".
  TextColumn get loadUnit => text().nullable().check(loadUnit.isIn(const ['kg', 'lb', 'level']))();
  RealColumn get baseLoad => real().nullable()();
  RealColumn get increment => real().nullable().check(increment.isBiggerThanValue(0))();

  /// JSON array of numbers, for stacks with uneven steps.
  TextColumn get availableLoads => text().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get archivedAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Which machines the user does an exercise on, with the setup note shown while logging.
@DataClassName('ExerciseEquipmentRow')
class ExerciseEquipment extends Table {
  TextColumn get exerciseId => text().references(Exercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get equipmentId => text().references(Equipment, #id, onDelete: KeyAction.cascade)();
  TextColumn get setupNotes => text().nullable()();
  TextColumn get sortKey => text()();

  @override
  Set<Column> get primaryKey => {exerciseId, equipmentId};
}
