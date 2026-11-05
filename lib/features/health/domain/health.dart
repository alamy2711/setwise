/// Health Connect as Setwise sees it (D20, D21): body weight both ways, steps read only. Plain Dart;
/// the plugin lives behind [HealthGateway] in `data/`.
library;

/// The package name Health Connect reports for records Setwise wrote. Those are Setwise's own
/// exports, so the import skips them (D20). It is the `applicationId` in
/// `android/app/build.gradle.kts`; change both together.
const setwisePackageName = 'com.setwise.app';

/// How far back each sync re-reads weight: Health Connect's default history limit (D20).
const healthSyncWindow = Duration(days: 30);

/// The measurement type that is synced. No other type is ever written to Health Connect.
const healthWeightTypeId = 'body_weight';

/// Whether Health Connect can be used on this phone.
enum HealthAvailability {
  available,

  /// Health Connect is an app on Android 13 and lower, and it isn't installed.
  notInstalled,

  /// Installed, but too old for Setwise (or not installed: Android reports both the same way).
  needsUpdate,

  /// Not on this phone at all (Android 8, or not Android).
  unsupported,
}

/// Why a sync or a steps read couldn't run.
enum HealthProblem {
  unsupported,
  notInstalled,
  needsUpdate,

  /// Setwise lacks one of READ_WEIGHT, WRITE_WEIGHT or READ_STEPS.
  permissionMissing,

  /// Health Connect refused or failed a call.
  failed;

  /// The problem behind an availability other than [HealthAvailability.available].
  static HealthProblem? of(HealthAvailability a) => switch (a) {
        HealthAvailability.available => null,
        HealthAvailability.notInstalled => notInstalled,
        HealthAvailability.needsUpdate => needsUpdate,
        HealthAvailability.unsupported => unsupported,
      };

  /// Installing or updating Health Connect from the store fixes it.
  bool get needsInstall => this == notInstalled || this == needsUpdate;
}

/// A Health Connect call that failed, and why.
class HealthException implements Exception {
  const HealthException(this.problem, [this.message]);

  final HealthProblem problem;
  final String? message;

  @override
  String toString() => 'HealthException($problem${message == null ? '' : ': $message'})';
}

/// A weight record read from Health Connect.
class HealthWeightRecord {
  const HealthWeightRecord({required this.id, required this.time, required this.kg, required this.sourcePackage});

  /// Health Connect's record id.
  final String id;
  final DateTime time;
  final double kg;

  /// The package name of the app that wrote it.
  final String sourcePackage;
}

/// A Setwise weight reading to write to Health Connect. The client record id and version make the
/// write an upsert: Health Connect replaces its copy when the version is higher (D20).
class HealthWeightWrite {
  const HealthWeightWrite({required this.clientRecordId, required this.version, required this.time, required this.kg});

  /// The reading's id.
  final String clientRecordId;

  /// The reading's `updated_at`, epoch ms.
  final int version;
  final DateTime time;
  final double kg;
}

/// Health Connect, behind an interface so the sync and the screens are tested without the plugin.
abstract interface class HealthGateway {
  Future<HealthAvailability> availability();

  /// Whether Setwise holds READ_WEIGHT, WRITE_WEIGHT and READ_STEPS.
  Future<bool> hasPermissions();

  /// Shows Health Connect's permission dialog. Returns whether all three are granted afterwards.
  /// Android stops showing the dialog after the user has said no twice; it then returns false at
  /// once.
  Future<bool> requestPermissions();

  /// Every weight record in [start, end), from every app.
  Future<List<HealthWeightRecord>> readWeights(DateTime start, DateTime end);

  /// Writes [weight], or replaces the copy with the same client record id.
  Future<void> upsertWeight(HealthWeightWrite weight);

  /// Deletes the weight record Setwise wrote with [clientRecordId]. Nothing to delete is not an
  /// error.
  Future<void> deleteWeight(String clientRecordId);

  /// The step total of each local day in [days] (midnight to midnight), in the same order.
  /// Health Connect's aggregate removes overlaps between sources (D21).
  Future<List<int>> dailySteps(List<DateTime> days);

  /// Opens the store on Health Connect, to install or update it.
  Future<void> install();
}

/// The gateway where Health Connect doesn't exist: tests, and the default before bootstrap
/// provides the plugin.
class UnsupportedHealthGateway implements HealthGateway {
  const UnsupportedHealthGateway();

  static const _error = HealthException(HealthProblem.unsupported);

  @override
  Future<HealthAvailability> availability() async => HealthAvailability.unsupported;

  @override
  Future<bool> hasPermissions() async => false;

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Future<List<HealthWeightRecord>> readWeights(DateTime start, DateTime end) async => throw _error;

  @override
  Future<void> upsertWeight(HealthWeightWrite weight) async => throw _error;

  @override
  Future<void> deleteWeight(String clientRecordId) async => throw _error;

  @override
  Future<List<int>> dailySteps(List<DateTime> days) async => throw _error;

  @override
  Future<void> install() async {}
}

/// What the sync is doing, for Settings. The last successful sync time is a setting
/// (`health.lastSyncAt`), not part of this.
class HealthSyncStatus {
  const HealthSyncStatus({this.syncing = false, this.problem});

  final bool syncing;

  /// Why the last sync stopped. Null after a successful one, or before the first.
  final HealthProblem? problem;
}

/// A Setwise reading deleted after it had been copied to Health Connect.
class HealthTombstone {
  const HealthTombstone({required this.clientRecordId, required this.deletedAt});

  final String clientRecordId;
  final int deletedAt;
}

/// What one import changed.
class HealthImportResult {
  const HealthImportResult({this.inserted = 0, this.updated = 0, this.deleted = 0});

  final int inserted;
  final int updated;
  final int deleted;
}

/// The sync's side of the database.
abstract interface class HealthSyncStore {
  Future<List<HealthTombstone>> tombstones();

  /// Drops [t] once its copy is gone. Leaves a tombstone that was written again since.
  Future<void> dropTombstone(HealthTombstone t);

  /// Setwise body-weight readings never exported, or changed since.
  Future<List<HealthWeightWrite>> pendingExports();

  /// Records that [w] is in Health Connect. A reading edited since it was read stays pending.
  Future<void> markExported(HealthWeightWrite w);

  /// How many exports and deletions are waiting.
  Future<int> pendingCount();

  /// [pendingCount], whenever readings or tombstones change.
  Stream<int> watchPending();

  /// Whether any Setwise reading in [start, end] has been exported.
  Future<bool> hasExportedBetween(DateTime start, DateTime end);

  /// Brings [records] (other apps' weights read for [start, end]) into the database, in one
  /// transaction: unknown record ids are inserted as read-only readings, changed ones updated,
  /// and, when [removeMissing], imported readings in the window that Health Connect no longer
  /// returned are deleted. Imported readings outside the window are never touched.
  Future<HealthImportResult> applyImport(
    List<HealthWeightRecord> records, {
    required DateTime start,
    required DateTime end,
    required bool removeMissing,
  });
}

/// Steps for the last days, oldest first, ending today (D21).
class StepsSummary {
  StepsSummary({required this.days, required this.counts}) : assert(days.length == counts.length && days.isNotEmpty);

  /// Local midnights, oldest first. The last one is today.
  final List<DateTime> days;
  final List<int> counts;

  int get today => counts.last;

  /// The daily average over the seven full days before today, or null with fewer days.
  double? get weekAverage {
    if (counts.length < 8) return null;
    final week = counts.sublist(counts.length - 8, counts.length - 1);
    return week.fold<int>(0, (a, b) => a + b) / week.length;
  }

  bool get isEmpty => counts.every((c) => c == 0);
}

/// The last [count] local days ending on the day of [now], as midnights, oldest first.
List<DateTime> lastLocalDays(DateTime now, int count) => [
      for (var i = count - 1; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
