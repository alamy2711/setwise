import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/ids.dart';
import '../../../core/utils/sort_key.dart';
import '../domain/body.dart';

MeasurementType _type(MeasurementTypeRow r) => MeasurementType(
      id: r.id,
      name: r.name,
      kind: MeasurementKind.fromDb(r.kind),
      isCustom: r.isCustom,
      sortKey: r.sortKey,
      archived: r.archivedAt != null,
    );

BodyMeasurement _measurement(BodyMeasurementRow r) => BodyMeasurement(
      id: r.id,
      typeId: r.typeId,
      measuredAt: fromMs(r.measuredAt),
      utcOffsetMinutes: r.utcOffsetMinutes,
      value: r.value,
      note: r.note,
      source: MeasurementSource.fromDb(r.source),
      externalId: r.externalId,
      externalOrigin: r.externalOrigin,
    );

ProgressPhoto _photo(ProgressPhotoRow r) => ProgressPhoto(
      id: r.id,
      takenAt: fromMs(r.takenAt),
      utcOffsetMinutes: r.utcOffsetMinutes,
      fileName: r.fileName,
      pose: PhotoPose.fromDb(r.pose),
      note: r.note,
    );

String? _clean(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

class DriftBodyRepository implements BodyRepository {
  DriftBodyRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  int get _now => _clock.now().ms;

  // ---------------------------------------------------------------------------------------------
  // Types

  @override
  Stream<List<MeasurementType>> watchTypes({bool includeArchived = false}) => (_db.select(_db.measurementTypes)
        ..where((t) => includeArchived ? const Constant(true) : t.archivedAt.isNull())
        ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
      .watch()
      .map((rows) => rows.map(_type).toList());

  @override
  Future<String> createType(String name, MeasurementKind kind) => _db.transaction(() async {
        final last = await (_db.select(_db.measurementTypes)
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey, mode: OrderingMode.desc)])
              ..limit(1))
            .getSingleOrNull();
        final id = newId();
        await _db.into(_db.measurementTypes).insert(MeasurementTypesCompanion.insert(
              id: id,
              name: name.trim(),
              kind: kind.dbValue,
              isCustom: const Value(true),
              sortKey: SortKey.after(last?.sortKey),
              createdAt: _now,
              updatedAt: _now,
            ));
        return id;
      });

  @override
  Future<void> renameType(String id, String name) => (_db.update(_db.measurementTypes)..where((t) => t.id.equals(id)))
      .write(MeasurementTypesCompanion(name: Value(name.trim()), updatedAt: Value(_now)));

  @override
  Future<void> setTypeArchived(String id, {required bool archived}) =>
      (_db.update(_db.measurementTypes)..where((t) => t.id.equals(id))).write(MeasurementTypesCompanion(
        archivedAt: Value(archived ? _now : null),
        updatedAt: Value(_now),
      ));

  @override
  Future<bool> deleteTypeIfUnused(String id) => _db.transaction(() async {
        final type = await (_db.select(_db.measurementTypes)..where((t) => t.id.equals(id))).getSingleOrNull();
        if (type == null || !type.isCustom) return false;
        final used = await (_db.select(_db.bodyMeasurements)
              ..where((t) => t.typeId.equals(id))
              ..limit(1))
            .getSingleOrNull();
        if (used != null) return false;
        await (_db.delete(_db.measurementTypes)..where((t) => t.id.equals(id))).go();
        return true;
      });

  @override
  Future<void> moveType(String id, int newIndex) => _db.transaction(() async {
        final rows = await (_db.select(_db.measurementTypes)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).get();
        final others = [for (final r in rows) if (r.id != id) r.sortKey];
        final i = newIndex.clamp(0, others.length);
        final key = SortKey.between(i == 0 ? null : others[i - 1], i == others.length ? null : others[i]);
        await (_db.update(_db.measurementTypes)..where((t) => t.id.equals(id)))
            .write(MeasurementTypesCompanion(sortKey: Value(key), updatedAt: Value(_now)));
      });

  // ---------------------------------------------------------------------------------------------
  // Readings

  @override
  Stream<List<MeasurementSummary>> watchSummaries() => _db
      .customSelect(
        '''
        SELECT t.*,
          (SELECT COUNT(*) FROM body_measurements m WHERE m.type_id = t.id) AS n
        FROM measurement_types t WHERE t.archived_at IS NULL ORDER BY t.sort_key
        ''',
        readsFrom: {_db.measurementTypes, _db.bodyMeasurements},
      )
      .watch()
      .asyncMap((rows) async {
        final out = <MeasurementSummary>[];
        for (final r in rows) {
          final type = _type(_db.measurementTypes.map(r.data));
          // Two rows per type through the (type_id, measured_at) index.
          final last = await (_db.select(_db.bodyMeasurements)
                ..where((m) => m.typeId.equals(type.id))
                ..orderBy([
                  (m) => OrderingTerm(expression: m.measuredAt, mode: OrderingMode.desc),
                  (m) => OrderingTerm(expression: m.createdAt, mode: OrderingMode.desc),
                ])
                ..limit(2))
              .get();
          out.add(MeasurementSummary(
            type: type,
            count: r.read<int>('n'),
            latest: last.isEmpty ? null : _measurement(last[0]),
            previous: last.length < 2 ? null : _measurement(last[1]),
          ));
        }
        return out;
      });

  @override
  Stream<List<BodyMeasurement>> watchMeasurements(String typeId) => (_db.select(_db.bodyMeasurements)
        ..where((m) => m.typeId.equals(typeId))
        ..orderBy([(m) => OrderingTerm(expression: m.measuredAt), (m) => OrderingTerm(expression: m.createdAt)]))
      .watch()
      .map((rows) => rows.map(_measurement).toList());

  @override
  Future<String> addMeasurement(String typeId, {required double value, required DateTime at, String? note}) async {
    final id = newId();
    await _db.into(_db.bodyMeasurements).insert(BodyMeasurementsCompanion.insert(
          id: id,
          typeId: typeId,
          measuredAt: at.ms,
          utcOffsetMinutes: at.timeZoneOffset.inMinutes,
          value: value,
          note: Value(_clean(note)),
          createdAt: _now,
          updatedAt: _now,
        ));
    return id;
  }

  Future<BodyMeasurementRow> _editable(String id) async {
    final row = await (_db.select(_db.bodyMeasurements)..where((t) => t.id.equals(id))).getSingle();
    if (row.source != MeasurementSource.setwise.dbValue) {
      throw StateError('Readings imported from Health Connect are read-only');
    }
    return row;
  }

  @override
  Future<void> updateMeasurement(String id, {double? value, DateTime? at, String? note}) => _db.transaction(() async {
        await _editable(id);
        await (_db.update(_db.bodyMeasurements)..where((t) => t.id.equals(id))).write(BodyMeasurementsCompanion(
          value: value == null ? const Value.absent() : Value(value),
          measuredAt: at == null ? const Value.absent() : Value(at.ms),
          utcOffsetMinutes: at == null ? const Value.absent() : Value(at.timeZoneOffset.inMinutes),
          note: note == null ? const Value.absent() : Value(_clean(note)),
          updatedAt: Value(_now),
        ));
      });

  @override
  Future<BodyMeasurement> deleteMeasurement(String id) => _db.transaction(() async {
        final row = await _editable(id);
        await (_db.delete(_db.bodyMeasurements)..where((t) => t.id.equals(id))).go();
        if (row.exportedVersion != null) {
          await _db.into(_db.healthDeletions).insertOnConflictUpdate(
                HealthDeletionsCompanion.insert(clientRecordId: id, deletedAt: _now),
              );
        }
        return _measurement(row);
      });

  /// Undo puts the reading back as it was. It is exported again on the next sync (a Health
  /// Connect upsert by client record id), and any tombstone for it is dropped.
  @override
  Future<void> restoreMeasurement(BodyMeasurement m) => _db.transaction(() async {
        await (_db.delete(_db.healthDeletions)..where((t) => t.clientRecordId.equals(m.id))).go();
        await _db.into(_db.bodyMeasurements).insert(
              BodyMeasurementsCompanion.insert(
                id: m.id,
                typeId: m.typeId,
                measuredAt: m.measuredAt.ms,
                utcOffsetMinutes: m.utcOffsetMinutes,
                value: m.value,
                note: Value(m.note),
                createdAt: _now,
                updatedAt: _now,
                source: Value(m.source.dbValue),
                externalId: Value(m.externalId),
                externalOrigin: Value(m.externalOrigin),
              ),
            );
      });

  // ---------------------------------------------------------------------------------------------
  // Photos

  @override
  Stream<List<ProgressPhoto>> watchPhotos() => (_db.select(_db.progressPhotos)
        ..orderBy([
          (p) => OrderingTerm(expression: p.takenAt, mode: OrderingMode.desc),
          (p) => OrderingTerm(expression: p.createdAt, mode: OrderingMode.desc),
        ]))
      .watch()
      .map((rows) => rows.map(_photo).toList());

  @override
  Future<String> addPhoto({required String fileName, required DateTime takenAt, PhotoPose? pose, String? note}) async {
    final id = newId();
    await _db.into(_db.progressPhotos).insert(ProgressPhotosCompanion.insert(
          id: id,
          takenAt: takenAt.ms,
          utcOffsetMinutes: takenAt.timeZoneOffset.inMinutes,
          fileName: fileName,
          pose: Value(pose?.dbValue),
          note: Value(_clean(note)),
          createdAt: _now,
          updatedAt: _now,
        ));
    return id;
  }

  @override
  Future<void> updatePhoto(String id, {PhotoPose? pose, bool clearPose = false, DateTime? takenAt, String? note}) =>
      (_db.update(_db.progressPhotos)..where((t) => t.id.equals(id))).write(ProgressPhotosCompanion(
        pose: clearPose ? const Value(null) : (pose == null ? const Value.absent() : Value(pose.dbValue)),
        takenAt: takenAt == null ? const Value.absent() : Value(takenAt.ms),
        utcOffsetMinutes: takenAt == null ? const Value.absent() : Value(takenAt.timeZoneOffset.inMinutes),
        note: note == null ? const Value.absent() : Value(_clean(note)),
        updatedAt: Value(_now),
      ));

  @override
  Future<ProgressPhoto> deletePhoto(String id) => _db.transaction(() async {
        final row = await (_db.select(_db.progressPhotos)..where((t) => t.id.equals(id))).getSingle();
        await (_db.delete(_db.progressPhotos)..where((t) => t.id.equals(id))).go();
        return _photo(row);
      });
}
