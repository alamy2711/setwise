import 'package:drift/drift.dart';

import '../app_database.dart';

/// Measurement types every install has. Ids are stable slugs, so the UI can name them in the
/// user's language and backups from any version line up.
const builtinMeasurementTypes = [
  (id: 'body_weight', name: 'Body weight', kind: 'mass'),
  (id: 'body_fat', name: 'Body fat', kind: 'percent'),
  (id: 'waist', name: 'Waist', kind: 'length'),
  (id: 'chest', name: 'Chest', kind: 'length'),
  (id: 'hips', name: 'Hips', kind: 'length'),
  (id: 'arms', name: 'Arms', kind: 'length'),
  (id: 'thighs', name: 'Thighs', kind: 'length'),
];

/// Inserts the built-in rows that are missing. Rows that exist, including ones the user renamed
/// or archived, are left alone. Runs on create, after the v2 migration and after a restore (D19).
Future<void> ensureBuiltinRows(AppDatabase db, {required int nowMs}) async {
  await db.batch((b) {
    b.insertAll(db.measurementTypes, [
      for (var i = 0; i < builtinMeasurementTypes.length; i++)
        MeasurementTypesCompanion.insert(
          id: builtinMeasurementTypes[i].id,
          name: builtinMeasurementTypes[i].name,
          kind: builtinMeasurementTypes[i].kind,
          // Built-ins sort ahead of anything the user adds ('V'… from SortKey.after).
          sortKey: 'A${String.fromCharCode(0x30 + i)}',
          createdAt: nowMs,
          updatedAt: nowMs,
        ),
    ], mode: InsertMode.insertOrIgnore);
  });
}
