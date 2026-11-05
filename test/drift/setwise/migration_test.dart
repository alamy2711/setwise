// Migration tests (DATABASE.md, "Migrations and integrity"). When schema v2 lands,
// `dart run drift_dev make-migrations` adds step tests here that migrate real data from v1.
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';

import 'generated/schema.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('a fresh database matches the checked-in v1 schema dump', () async {
    final schema = await verifier.schemaAt(1);
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 1);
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
}
