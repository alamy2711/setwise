import 'package:drift/drift.dart';

// Schema v3 (Phase 5): Health Connect sync state and insight dismissals.

/// A Setwise reading that was copied to Health Connect and then deleted here. The next sync
/// deletes the copy there by its client record id (the reading's id) and drops the row (D20).
/// Written in the same transaction as the delete, so a failed or offline sync loses nothing.
@DataClassName('HealthDeletionRow')
class HealthDeletions extends Table {
  TextColumn get clientRecordId => text()();
  IntColumn get deletedAt => integer()();

  @override
  Set<Column> get primaryKey => {clientRecordId};
}

/// An insight the user dismissed (D23). `key` names the rule and its subject
/// (`plateau:<exercise>:<equipment>`); `fingerprint` describes the data it was based on. The
/// insight stays hidden while its fingerprint matches, and comes back when the data changes.
@DataClassName('InsightDismissalRow')
class InsightDismissals extends Table {
  TextColumn get key => text()();
  TextColumn get fingerprint => text()();
  IntColumn get dismissedAt => integer()();

  @override
  Set<Column> get primaryKey => {key};
}
