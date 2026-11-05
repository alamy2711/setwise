import '../../../core/units/load.dart';

/// What a measurement type measures. Stored values are canonical: kg, cm or % (D16).
enum MeasurementKind {
  mass('mass'),
  length('length'),
  percent('percent');

  const MeasurementKind(this.dbValue);

  final String dbValue;

  static MeasurementKind fromDb(String v) => values.firstWhere((k) => k.dbValue == v);
}

/// How lengths are shown and entered. A setting (`unit.length`); values are stored in cm.
enum LengthUnit {
  cm('cm'),
  inch('in');

  const LengthUnit(this.dbValue);

  final String dbValue;

  static LengthUnit fromDb(Object? v) => v == 'in' ? inch : cm;
}

const double cmPerInch = 2.54;

/// Converts between stored (canonical) values and what the user sees, for one kind.
///
/// Mass follows the default load unit (kg or lb), length follows [LengthUnit], percent is as is.
class MeasurementUnits {
  const MeasurementUnits({this.mass = LoadUnit.kg, this.length = LengthUnit.cm});

  final LoadUnit mass;
  final LengthUnit length;

  double toDisplay(MeasurementKind kind, double canonical) => switch (kind) {
        MeasurementKind.mass => mass == LoadUnit.lb ? canonical / kgPerLb : canonical,
        MeasurementKind.length => length == LengthUnit.inch ? canonical / cmPerInch : canonical,
        MeasurementKind.percent => canonical,
      };

  double toCanonical(MeasurementKind kind, double display) => switch (kind) {
        MeasurementKind.mass => mass == LoadUnit.lb ? display * kgPerLb : display,
        MeasurementKind.length => length == LengthUnit.inch ? display * cmPerInch : display,
        MeasurementKind.percent => display,
      };

  /// The unit symbol shown next to a value of [kind]: kg, lb, cm, in or %.
  String symbol(MeasurementKind kind) => switch (kind) {
        MeasurementKind.mass => mass == LoadUnit.lb ? 'lb' : 'kg',
        MeasurementKind.length => length.dbValue,
        MeasurementKind.percent => '%',
      };

  /// The +/− step on the entry pad, in display units.
  double step(MeasurementKind kind) => switch (kind) {
        MeasurementKind.mass => mass == LoadUnit.lb ? 0.2 : 0.1,
        MeasurementKind.length => length == LengthUnit.inch ? 0.25 : 0.5,
        MeasurementKind.percent => 0.1,
      };
}

class MeasurementType {
  const MeasurementType({
    required this.id,
    required this.name,
    required this.kind,
    required this.isCustom,
    required this.sortKey,
    this.archived = false,
  });

  /// A slug for built-in types (`body_weight`, `waist`, …), a UUID for the user's own.
  final String id;

  /// The stored name. Built-in types are shown with a translated label instead.
  final String name;
  final MeasurementKind kind;
  final bool isCustom;
  final String sortKey;
  final bool archived;
}

/// Where a reading came from (D20).
enum MeasurementSource {
  /// Logged in Setwise. Editable; body weight may be copied to Health Connect.
  setwise('setwise'),

  /// Imported from Health Connect. Read-only here: it is changed or removed in the app that wrote
  /// it, and the next sync follows.
  healthConnect('health_connect');

  const MeasurementSource(this.dbValue);

  final String dbValue;

  static MeasurementSource fromDb(String v) => v == 'health_connect' ? healthConnect : setwise;
}

class BodyMeasurement {
  const BodyMeasurement({
    required this.id,
    required this.typeId,
    required this.measuredAt,
    required this.utcOffsetMinutes,
    required this.value,
    this.note,
    this.source = MeasurementSource.setwise,
    this.externalId,
    this.externalOrigin,
  });

  final String id;
  final String typeId;
  final DateTime measuredAt;
  final int utcOffsetMinutes;

  /// Canonical: kg, cm or %.
  final double value;
  final String? note;

  final MeasurementSource source;

  /// The Health Connect record id, for imported readings.
  final String? externalId;

  /// The package name of the app that wrote an imported reading to Health Connect.
  final String? externalOrigin;

  bool get isImported => source == MeasurementSource.healthConnect;
}

/// One type's latest reading and the one before it, for the Body overview.
class MeasurementSummary {
  const MeasurementSummary({required this.type, required this.count, this.latest, this.previous});

  final MeasurementType type;
  final BodyMeasurement? latest;
  final BodyMeasurement? previous;
  final int count;

  /// Change from the previous reading, canonical units.
  double? get change => latest == null || previous == null ? null : latest!.value - previous!.value;
}

enum PhotoPose {
  front('front'),
  side('side'),
  back('back'),
  other('other');

  const PhotoPose(this.dbValue);

  final String dbValue;

  static PhotoPose? fromDb(String? v) => v == null ? null : values.firstWhere((p) => p.dbValue == v);
}

class ProgressPhoto {
  const ProgressPhoto({
    required this.id,
    required this.takenAt,
    required this.utcOffsetMinutes,
    required this.fileName,
    this.pose,
    this.note,
  });

  final String id;
  final DateTime takenAt;
  final int utcOffsetMinutes;

  /// The file's name inside the app's photo folder (D17).
  final String fileName;
  final PhotoPose? pose;
  final String? note;
}

abstract interface class BodyRepository {
  // Types, in their order (built-ins first).
  Stream<List<MeasurementType>> watchTypes({bool includeArchived = false});
  Future<String> createType(String name, MeasurementKind kind);
  Future<void> renameType(String id, String name);
  Future<void> setTypeArchived(String id, {required bool archived});

  /// Deletes a custom type with no readings. Returns false (deleting nothing) otherwise.
  Future<bool> deleteTypeIfUnused(String id);
  Future<void> moveType(String id, int newIndex);

  // Readings
  /// Every visible type with its latest two readings.
  Stream<List<MeasurementSummary>> watchSummaries();

  /// A type's readings, oldest first.
  Stream<List<BodyMeasurement>> watchMeasurements(String typeId);
  Future<String> addMeasurement(String typeId, {required double value, required DateTime at, String? note});
  /// Imported readings are read-only: throws [StateError] for one.
  Future<void> updateMeasurement(String id, {double? value, DateTime? at, String? note});

  /// Deletes and returns the reading, for Undo with [restoreMeasurement]. A reading that was
  /// copied to Health Connect leaves a tombstone, so the next sync deletes the copy too (D20).
  /// Imported readings are read-only: throws [StateError] for one.
  Future<BodyMeasurement> deleteMeasurement(String id);
  Future<void> restoreMeasurement(BodyMeasurement m);

  // Photos (rows only; the files are handled by the photo store)
  /// Newest first.
  Stream<List<ProgressPhoto>> watchPhotos();
  Future<String> addPhoto({required String fileName, required DateTime takenAt, PhotoPose? pose, String? note});
  Future<void> updatePhoto(String id, {PhotoPose? pose, bool clearPose = false, DateTime? takenAt, String? note});
  Future<ProgressPhoto> deletePhoto(String id);
}
