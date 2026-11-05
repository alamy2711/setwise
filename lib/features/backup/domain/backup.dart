/// Backups (ARCHITECTURE D11): a zip holding `data.json` with every table, plus `photos/` from
/// Phase 4. Import validates the whole file before touching any data.
library;

/// The backup format this build writes. Bump when the JSON layout (not the schema) changes.
const int backupFormatVersion = 1;

const String backupAppId = 'setwise';
const String backupDataFile = 'data.json';

/// Reserved for progress photos (Phase 4).
const String backupPhotosDir = 'photos/';

/// Why a backup was refused. Each maps to one message in the UI.
enum BackupProblem {
  /// Not a zip, or a damaged one.
  unreadable,

  /// The zip has no data.json.
  missingData,

  /// data.json is not valid JSON or does not have the expected shape.
  malformed,

  /// Another app's file.
  notSetwise,

  /// Written by a newer backup format than this build understands.
  unsupportedFormat,

  /// Written by a newer app version whose database this build cannot read.
  newerSchema,

  /// Mentions a table or column this database does not have.
  unknownTable,
  unknownColumn,

  /// The rows don't fit together (a broken reference or a missing required value).
  integrity,
}

class BackupException implements Exception {
  const BackupException(this.problem, [this.detail]);

  final BackupProblem problem;

  /// For logs and tests: which table, column or constraint.
  final String? detail;

  @override
  String toString() => 'BackupException(${problem.name}${detail == null ? '' : ': $detail'})';
}

/// A validated backup, ready to restore.
class BackupData {
  const BackupData({
    required this.formatVersion,
    required this.schemaVersion,
    required this.exportedAt,
    required this.tables,
  });

  final int formatVersion;
  final int schemaVersion;
  final DateTime? exportedAt;

  /// Table name → rows (column → SQLite value: null, int, double or String).
  final Map<String, List<Map<String, Object?>>> tables;

  int count(String table) => tables[table]?.length ?? 0;

  /// Workouts that are not in the trash, for the confirmation message.
  int get workoutCount =>
      (tables['workout_sessions'] ?? const []).where((r) => r['deleted_at'] == null).length;
}
