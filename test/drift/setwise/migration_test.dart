// ignore_for_file: prefer_single_quotes
// Migration tests (DATABASE.md, "Migrations and integrity"). Every schema version gets a step test
// that migrates real data from the version before it.
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/seed/builtin_rows.dart';

import 'generated/schema.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('a fresh database matches the checked-in schema dump', () async {
    final schema = await verifier.schemaAt(AppDatabase.currentSchemaVersion);
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, AppDatabase.currentSchemaVersion);
    await db.close();
  });

  test('createAll produces exactly the tables and indexes the code declares', () async {
    final db = AppDatabase(await verifier.startAt(AppDatabase.currentSchemaVersion));
    await db.validateDatabaseSchema();
    await db.close();
  });

  test('every declared schema version has a dump', () {
    expect(GeneratedHelper.versions, contains(AppDatabase.currentSchemaVersion));
  });

  test('a new database has the built-in measurement types', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final rows = await db.select(db.measurementTypes).get();
    expect(rows.map((r) => r.id), containsAll(builtinMeasurementTypes.map((t) => t.id)));
    await db.close();
  });

  group('v1 → v2', () {
    test('matches the v2 schema dump', () async {
      final connection = await verifier.startAt(1);
      final db = AppDatabase(connection);
      await verifier.migrateAndValidate(db, 2);
      await db.close();
    });

    test('keeps every v1 row and adds the Phase 4 tables', () async {
      final schema = await verifier.schemaAt(1);
      final raw = schema.rawDatabase;
      // A v1 database with a finished workout in it.
      raw.execute("INSERT INTO categories (id, name, is_custom, sort_key) VALUES ('chest', 'Chest', 0, 'a0')");
      raw.execute(
        "INSERT INTO exercises (id, source, name, search_text, category_id, tracking_type, created_at, updated_at) "
        "VALUES ('ex1', 'custom', 'Bench press', 'bench press', 'chest', 'weight_reps', 1, 1)",
      );
      raw.execute(
        "INSERT INTO workout_sessions (id, status, started_at, ended_at, utc_offset_minutes, template_id, notes, created_at, updated_at) "
        "VALUES ('s1', 'finished', 1000, 2000, 60, NULL, 'Felt strong', 1000, 2000)",
      );
      raw.execute(
        "INSERT INTO session_exercises (id, session_id, exercise_id, sort_key, exercise_name_snapshot, tracking_type_snapshot, created_at, updated_at) "
        "VALUES ('se1', 's1', 'ex1', 'V', 'Bench press', 'weight_reps', 1000, 1000)",
      );
      raw.execute(
        "INSERT INTO workout_sets (id, session_exercise_id, sort_key, set_type, load_value, load_unit, reps, completed_at, created_at, updated_at) "
        "VALUES ('w1', 'se1', 'V', 'working', 100, 'kg', 5, 1500, 1000, 1500)",
      );

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 2);

      final session = await (db.select(db.workoutSessions)..where((t) => t.id.equals('s1'))).getSingle();
      expect(session.notes, 'Felt strong');
      expect(session.templateId, isNull);
      final set = await (db.select(db.workoutSets)..where((t) => t.id.equals('w1'))).getSingle();
      expect(set.loadKg, 100);
      expect(set.reps, 5);

      final types = await db.select(db.measurementTypes).get();
      expect(types.map((t) => t.id), containsAll(builtinMeasurementTypes.map((t) => t.id)));
      for (final table in ['workout_templates', 'collections', 'tags', 'body_measurements', 'notes']) {
        expect(await db.customSelect('SELECT * FROM $table').get(), isEmpty, reason: table);
      }
      final fk = await db.customSelect('PRAGMA foreign_key_check').get();
      expect(fk, isEmpty);
      await db.close();
    });
  });
}
