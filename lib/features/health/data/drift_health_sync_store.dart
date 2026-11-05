import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/ids.dart';
import '../../body/domain/body.dart';
import '../domain/health.dart';

/// Body-weight readings waiting to be copied, plus tombstones waiting to be deleted. The SQL text
/// is used by no other watcher (Drift shares stream queries by text).
const _pendingSql = '''
SELECT
  (SELECT COUNT(*) FROM body_measurements
    WHERE type_id = 'body_weight' AND source = 'setwise'
      AND (exported_version IS NULL OR exported_version <> updated_at))
  + (SELECT COUNT(*) FROM health_deletions) AS health_pending
''';

class DriftHealthSyncStore implements HealthSyncStore {
  DriftHealthSyncStore(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  @override
  Future<List<HealthTombstone>> tombstones() async => [
        for (final r in await _db.select(_db.healthDeletions).get())
          HealthTombstone(clientRecordId: r.clientRecordId, deletedAt: r.deletedAt),
      ];

  @override
  Future<void> dropTombstone(HealthTombstone t) => (_db.delete(_db.healthDeletions)
        ..where((d) => d.clientRecordId.equals(t.clientRecordId) & d.deletedAt.equals(t.deletedAt)))
      .go();

  Expression<bool> _ownWeights($BodyMeasurementsTable m) =>
      m.typeId.equals(healthWeightTypeId) & m.source.equals(MeasurementSource.setwise.dbValue);

  @override
  Future<List<HealthWeightWrite>> pendingExports() async {
    final rows = await (_db.select(_db.bodyMeasurements)
          ..where((m) =>
              _ownWeights(m) & (m.exportedVersion.isNull() | m.exportedVersion.equalsExp(m.updatedAt).not()))
          ..orderBy([(m) => OrderingTerm(expression: m.measuredAt)]))
        .get();
    return [
      for (final r in rows)
        HealthWeightWrite(clientRecordId: r.id, version: r.updatedAt, time: fromMs(r.measuredAt), kg: r.value),
    ];
  }

  @override
  Future<void> markExported(HealthWeightWrite w) =>
      (_db.update(_db.bodyMeasurements)..where((m) => m.id.equals(w.clientRecordId) & m.updatedAt.equals(w.version)))
          .write(BodyMeasurementsCompanion(exportedVersion: Value(w.version)));

  Selectable<int> get _pending => _db
      .customSelect(_pendingSql, readsFrom: {_db.bodyMeasurements, _db.healthDeletions})
      .map((r) => r.read<int>('health_pending'));

  @override
  Future<int> pendingCount() => _pending.getSingle();

  @override
  Stream<int> watchPending() => _pending.watchSingle();

  @override
  Future<bool> hasExportedBetween(DateTime start, DateTime end) async {
    final row = await (_db.select(_db.bodyMeasurements)
          ..where((m) =>
              _ownWeights(m) & m.exportedVersion.isNotNull() & m.measuredAt.isBetweenValues(start.ms, end.ms))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  @override
  Future<HealthImportResult> applyImport(
    List<HealthWeightRecord> records, {
    required DateTime start,
    required DateTime end,
    required bool removeMissing,
  }) =>
      _db.transaction(() async {
        final now = _clock.now().ms;
        final imported = await (_db.select(_db.bodyMeasurements)
              ..where((m) => m.source.equals(MeasurementSource.healthConnect.dbValue)))
            .get();
        final byRecord = {for (final r in imported) ?r.externalId: r};
        final seen = <String>{};
        var inserted = 0, updated = 0, deleted = 0;

        for (final rec in records) {
          if (!seen.add(rec.id) || !rec.kg.isFinite || rec.kg <= 0) continue;
          final at = rec.time.toLocal();
          final offset = at.timeZoneOffset.inMinutes;
          final row = byRecord[rec.id];
          if (row == null) {
            await _db.into(_db.bodyMeasurements).insert(BodyMeasurementsCompanion.insert(
                  id: newId(),
                  typeId: healthWeightTypeId,
                  measuredAt: at.ms,
                  utcOffsetMinutes: offset,
                  value: rec.kg,
                  createdAt: now,
                  updatedAt: now,
                  source: Value(MeasurementSource.healthConnect.dbValue),
                  externalId: Value(rec.id),
                  externalOrigin: Value(rec.sourcePackage),
                ));
            inserted++;
          } else if (row.value != rec.kg ||
              row.measuredAt != at.ms ||
              row.externalOrigin != rec.sourcePackage ||
              row.typeId != healthWeightTypeId) {
            await (_db.update(_db.bodyMeasurements)..where((m) => m.id.equals(row.id))).write(BodyMeasurementsCompanion(
              typeId: const Value(healthWeightTypeId),
              measuredAt: Value(at.ms),
              utcOffsetMinutes: Value(offset),
              value: Value(rec.kg),
              externalOrigin: Value(rec.sourcePackage),
              updatedAt: Value(now),
            ));
            updated++;
          }
        }

        if (removeMissing) {
          for (final row in imported) {
            if (seen.contains(row.externalId) || row.measuredAt < start.ms || row.measuredAt > end.ms) continue;
            await (_db.delete(_db.bodyMeasurements)..where((m) => m.id.equals(row.id))).go();
            deleted++;
          }
        }
        return HealthImportResult(inserted: inserted, updated: updated, deleted: deleted);
      });
}
