// Drift's CHECK constraints reference the column being declared.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'exercise_tables.dart';
import 'reference_tables.dart';

// Schema v2 (Phase 4): collections, tags, body, recovery and notes.

/// A user-ordered list of exercises ("Machines I usually use").
@DataClassName('CollectionRow')
class Collections extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get sortKey => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CollectionItemRow')
@TableIndex(name: 'collection_items_exercise', columns: {#exerciseId})
class CollectionItems extends Table {
  TextColumn get collectionId => text().references(Collections, #id, onDelete: KeyAction.cascade)();
  TextColumn get exerciseId => text().references(Exercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get sortKey => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {collectionId, exerciseId};
}

/// A label for filtering the library. Names are unique ignoring case.
@DataClassName('TagRow')
@TableIndex.sql('CREATE UNIQUE INDEX tags_name ON tags (name COLLATE NOCASE)')
class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ExerciseTagRow')
@TableIndex(name: 'exercise_tags_tag', columns: {#tagId})
class ExerciseTags extends Table {
  TextColumn get exerciseId => text().references(Exercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId => text().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {exerciseId, tagId};
}

/// What can be measured. Built-in rows have slug ids and are re-created after a migration or a
/// restore (D19); the user's own have UUIDs.
@DataClassName('MeasurementTypeRow')
class MeasurementTypes extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get kind => text().check(kind.isIn(const ['mass', 'length', 'percent']))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  TextColumn get sortKey => text()();
  IntColumn get archivedAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// One reading, in the type's canonical unit: kg, cm or % (D16).
///
/// *(v3, Phase 5)* `source` says where it came from (D20). Readings logged in Setwise may be copied
/// to Health Connect; `exported_version` is the `updated_at` last written there (NULL: not yet).
/// Readings imported from Health Connect carry its record id (`external_id`) and the package
/// that wrote them (`external_origin`), and are read-only in Setwise.
@DataClassName('BodyMeasurementRow')
@TableIndex(name: 'body_measurements_type_time', columns: {#typeId, #measuredAt})
@TableIndex.sql(
  'CREATE UNIQUE INDEX body_measurements_external ON body_measurements (external_id) WHERE external_id IS NOT NULL',
)
class BodyMeasurements extends Table {
  TextColumn get id => text()();
  TextColumn get typeId => text().references(MeasurementTypes, #id, onDelete: KeyAction.restrict)();
  IntColumn get measuredAt => integer()();
  IntColumn get utcOffsetMinutes => integer()();
  RealColumn get value => real().check(value.isBiggerOrEqualValue(0))();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  // v3 (Phase 5)
  TextColumn get source =>
      text().withDefault(const Constant('setwise')).check(source.isIn(const ['setwise', 'health_connect']))();
  TextColumn get externalId => text().nullable()();
  TextColumn get externalOrigin => text().nullable()();
  IntColumn get exportedVersion => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A progress photo. The image is a file in the app's private storage; only its name is stored
/// (D17).
@DataClassName('ProgressPhotoRow')
@TableIndex(name: 'progress_photos_taken', columns: {#takenAt})
class ProgressPhotos extends Table {
  TextColumn get id => text()();
  IntColumn get takenAt => integer()();
  IntColumn get utcOffsetMinutes => integer()();
  TextColumn get fileName => text().unique()();
  TextColumn get pose => text().nullable().check(pose.isIn(const ['front', 'side', 'back', 'other']))();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// How a day felt. One row per local day (`YYYY-MM-DD`).
@DataClassName('DailyCheckinRow')
class DailyCheckins extends Table {
  TextColumn get id => text()();
  TextColumn get day => text().unique().check(day.length.equals(10))();
  IntColumn get sleepMinutes => integer().nullable().check(sleepMinutes.isBetweenValues(0, 1440))();
  IntColumn get energy => integer().nullable().check(energy.isBetweenValues(1, 5))();
  BoolColumn get isRestDay => boolean().withDefault(const Constant(false))();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Soreness in one muscle on a check-in day: 1 a little, 2 sore, 3 very sore.
@DataClassName('SorenessEntryRow')
class SorenessEntries extends Table {
  TextColumn get checkinId => text().references(DailyCheckins, #id, onDelete: KeyAction.cascade)();
  TextColumn get muscleId => text().references(MuscleGroups, #id)();
  IntColumn get level => integer().check(level.isBetweenValues(1, 3))();

  @override
  Set<Column> get primaryKey => {checkinId, muscleId};
}

/// Notes kept over time: general ones, or about an exercise or a machine (D18). `ref_id` points
/// at the exercise or equipment row; it has no foreign key because the target table depends on
/// `kind`, so deleting an exercise deletes its notes in the same transaction instead.
@DataClassName('NoteRow')
@TableIndex(name: 'notes_ref', columns: {#kind, #refId})
class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text().check(kind.isIn(const ['general', 'exercise', 'equipment']))();
  TextColumn get refId => text().nullable()();
  TextColumn get body => text()();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const ["CHECK ((kind = 'general') = (ref_id IS NULL))"];
}
