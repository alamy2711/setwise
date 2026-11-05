// Drift's CHECK constraints reference the column being declared.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'equipment_tables.dart';
import 'exercise_tables.dart';

/// At most one live active session (D12), enforced by the database, not only by the app.
@DataClassName('WorkoutSessionRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX workout_sessions_one_active ON workout_sessions (status) '
  "WHERE status = 'active' AND deleted_at IS NULL",
)
@TableIndex.sql(
  'CREATE INDEX workout_sessions_started ON workout_sessions (started_at) WHERE deleted_at IS NULL',
)
@TableIndex.sql(
  'CREATE INDEX workout_sessions_template ON workout_sessions (template_id) WHERE template_id IS NOT NULL',
)
class WorkoutSessions extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().nullable()();
  TextColumn get status => text().check(status.isIn(const ['active', 'finished']))();
  IntColumn get startedAt => integer()();
  IntColumn get endedAt => integer().nullable()();
  IntColumn get utcOffsetMinutes => integer()();
  TextColumn get gymId => text().nullable().references(Gyms, #id, onDelete: KeyAction.setNull)();

  /// The template it was started from. Provenance only, with no foreign key: deleting a template
  /// clears it in the same transaction (D15).
  TextColumn get templateId => text().nullable()();
  TextColumn get notes => text().nullable()();

  /// Lets the rest timer survive process death (D7).
  IntColumn get restTimerEndsAt => integer().nullable()();
  IntColumn get restTimerTotalMs => integer().nullable()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SessionExerciseRow')
@TableIndex(name: 'session_exercises_exercise_equipment', columns: {#exerciseId, #equipmentId})
@TableIndex(name: 'session_exercises_session_order', columns: {#sessionId, #sortKey})
class SessionExercises extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(WorkoutSessions, #id, onDelete: KeyAction.cascade)();
  TextColumn get exerciseId => text().references(Exercises, #id, onDelete: KeyAction.restrict)();
  TextColumn get equipmentId => text().nullable().references(Equipment, #id, onDelete: KeyAction.restrict)();
  TextColumn get sortKey => text()();
  TextColumn get exerciseNameSnapshot => text()();
  TextColumn get equipmentNameSnapshot => text().nullable()();
  TextColumn get trackingTypeSnapshot => text().check(trackingTypeSnapshot.isIn(trackingTypes))();
  TextColumn get supersetKey => text().nullable()();
  IntColumn get restSeconds => integer().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('WorkoutSetRow')
@TableIndex(name: 'workout_sets_order', columns: {#sessionExerciseId, #sortKey})
class WorkoutSets extends Table {
  TextColumn get id => text()();
  TextColumn get sessionExerciseId =>
      text().references(SessionExercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get sortKey => text()();
  TextColumn get setType =>
      text().check(setType.isIn(const ['warmup', 'working', 'drop', 'failure', 'backoff']))();
  RealColumn get loadValue => real().nullable()();
  TextColumn get loadUnit => text().nullable().check(loadUnit.isIn(const ['kg', 'lb', 'level']))();

  /// Kilograms for analytics (D3): `lb` is converted, `level` stays NULL.
  RealColumn get loadKg => real().nullable().generatedAs(
        const CustomExpression<double>(
          "CASE load_unit WHEN 'kg' THEN load_value WHEN 'lb' THEN load_value * 0.45359237 END",
        ),
      )();
  IntColumn get reps => integer().nullable().check(reps.isBiggerOrEqualValue(0))();
  IntColumn get durationMs => integer().nullable().check(durationMs.isBiggerOrEqualValue(0))();
  RealColumn get distanceM => real().nullable().check(distanceM.isBiggerOrEqualValue(0))();
  /// 1–10 in half steps.
  RealColumn get rpe => real().nullable().check(
        const CustomExpression<bool>('rpe BETWEEN 1 AND 10 AND rpe * 2 = CAST(rpe * 2 AS INTEGER)'),
      )();
  IntColumn get rir => integer().nullable().check(rir.isBetweenValues(0, 10))();
  IntColumn get completedAt => integer().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

