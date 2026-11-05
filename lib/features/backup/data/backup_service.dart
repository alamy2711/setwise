import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../../../core/database/connection.dart';
import '../../../core/database/seed/builtin_rows.dart';
import '../../../core/database/seed/dataset_seeder.dart';
import '../../../core/time/clock.dart';
import '../domain/backup.dart';

/// Exports every table to JSON and restores it inside one transaction (D11).
///
/// Works on any [AppDatabase], so tests run it against in-memory databases. File access (the
/// safety copy) only happens when a [DatabaseLocation] is given.
class BackupService {
  BackupService(this._db, {required this.clock, required this.loadDataset, this.location});

  final AppDatabase _db;
  final Clock clock;

  /// The bundled exercise dataset, seeded after a restore.
  final Future<Map<String, Object?>> Function() loadDataset;

  /// Where the database file lives, for the pre-restore safety copy. Null in tests.
  final DatabaseLocation? location;

  /// State that describes this phone rather than the user's data: Health Connect sync
  /// bookkeeping (D20). It is never exported, and a restore leaves it to this phone.
  static const deviceTables = {'health_deletions'};
  static const deviceColumns = {'exported_version'};

  /// Tables in dependency order (as declared on the database: parents before children).
  List<TableInfo<Table, Object?>> get _tables =>
      [for (final t in _db.allTables) if (!deviceTables.contains(t.actualTableName)) t];

  /// Stored columns only: the generated `load_kg` is recomputed by SQLite, and device state is
  /// left out.
  static List<GeneratedColumn<Object>> storedColumns(TableInfo<Table, Object?> t) =>
      [for (final c in t.$columns) if (c.generatedAs == null && !deviceColumns.contains(c.name)) c];

  static List<String> _primaryKey(TableInfo<Table, Object?> t) {
    final pk = t.$primaryKey;
    return [for (final c in t.$columns) if (pk.contains(c)) c.name];
  }

  // ---------------------------------------------------------------------------------------------
  // Export

  /// Every row of every table, ordered by primary key, so the same data always gives the same JSON.
  Future<Map<String, Object?>> exportData() async {
    final tables = <String, Object?>{};
    for (final t in _tables) {
      final columns = storedColumns(t).map((c) => c.name).toList();
      final pk = _primaryKey(t);
      final order = pk.isEmpty ? columns : pk;
      final rows = await _db
          .customSelect(
            'SELECT ${columns.map(_q).join(', ')} FROM ${_q(t.actualTableName)} '
            'ORDER BY ${order.map(_q).join(', ')}',
          )
          .get();
      tables[t.actualTableName] = [
        for (final r in rows) {for (final c in columns) c: r.data[c]},
      ];
    }
    return {
      'app': backupAppId,
      'formatVersion': backupFormatVersion,
      'schemaVersion': AppDatabase.currentSchemaVersion,
      'exportedAt': clock.now().toUtc().toIso8601String(),
      'tables': tables,
    };
  }

  /// The data.json text for [data].
  static String encode(Map<String, Object?> data) => jsonEncode(data);

  /// `setwise-backup-2026-11-05.zip`, using the local date.
  String fileName() {
    final d = clock.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'setwise-backup-${d.year}-${two(d.month)}-${two(d.day)}.zip';
  }

  // ---------------------------------------------------------------------------------------------
  // Validate

  /// Checks a decoded data.json against this database and returns it as [BackupData].
  /// Throws [BackupException], changing nothing, when anything is off.
  BackupData validate(Map<String, Object?> json) {
    if (json['app'] != backupAppId) throw const BackupException(BackupProblem.notSetwise);
    final format = json['formatVersion'];
    final schema = json['schemaVersion'];
    if (format is! int || schema is! int || format < 1 || schema < 1) {
      throw const BackupException(BackupProblem.malformed, 'versions');
    }
    if (format > backupFormatVersion) throw BackupException(BackupProblem.unsupportedFormat, '$format');
    if (schema > AppDatabase.currentSchemaVersion) throw BackupException(BackupProblem.newerSchema, '$schema');
    final rawTables = json['tables'];
    if (rawTables is! Map<String, Object?>) throw const BackupException(BackupProblem.malformed, 'tables');

    final upgraded = upgradeBackup(schema, rawTables);
    final known = {for (final t in _tables) t.actualTableName: t};
    final tables = <String, List<Map<String, Object?>>>{};
    for (final entry in upgraded.entries) {
      final table = known[entry.key];
      if (table == null) throw BackupException(BackupProblem.unknownTable, entry.key);
      final columns = {for (final c in storedColumns(table)) c.name};
      final rows = entry.value;
      if (rows is! List) throw BackupException(BackupProblem.malformed, entry.key);
      final parsed = <Map<String, Object?>>[];
      for (final row in rows) {
        if (row is! Map<String, Object?>) throw BackupException(BackupProblem.malformed, entry.key);
        for (final MapEntry(:key, :value) in row.entries) {
          if (!columns.contains(key)) throw BackupException(BackupProblem.unknownColumn, '${entry.key}.$key');
          if (value != null && value is! num && value is! String && value is! bool) {
            throw BackupException(BackupProblem.malformed, '${entry.key}.$key');
          }
        }
        parsed.add(row);
      }
      tables[entry.key] = parsed;
    }
    final exportedAt = json['exportedAt'];
    return BackupData(
      formatVersion: format,
      schemaVersion: schema,
      exportedAt: exportedAt is String ? DateTime.tryParse(exportedAt) : null,
      tables: tables,
    );
  }

  /// Brings tables written by an older schema up to the current one, mirroring the Drift
  /// migrations. v1 → v2 only added tables, so a v1 backup simply has none of them, and the
  /// built-in measurement types are added after the restore (D19). v2 → v3 added tables and
  /// columns with defaults, which the insert leaves to SQLite.
  Map<String, Object?> upgradeBackup(int fromVersion, Map<String, Object?> tables) => tables;

  // ---------------------------------------------------------------------------------------------
  // Restore

  /// Saves the current database aside, then replaces every row with [data] in one transaction.
  /// If any row doesn't fit (a broken reference, a missing required value) nothing changes.
  /// Returns the safety copy, if one was made.
  Future<File?> restore(BackupData data) async {
    final copy = await _safetyCopy();
    final tables = _tables;
    try {
      await _db.transaction(() async {
        await _db.customStatement('PRAGMA defer_foreign_keys = ON');
        // Readings this phone copied to Health Connect. Those the backup doesn't bring back get a
        // tombstone below, so the next sync removes their copies there too (D20).
        final exported = await _db
            .customSelect('SELECT id FROM body_measurements WHERE exported_version IS NOT NULL')
            .map((r) => r.read<String>('id'))
            .get();
        // RESTRICT actions fire immediately even when checks are deferred, so children go first.
        for (final t in tables.reversed) {
          await _db.customStatement('DELETE FROM ${_q(t.actualTableName)}');
        }
        for (final t in tables) {
          for (final row in data.tables[t.actualTableName] ?? const <Map<String, Object?>>[]) {
            final cols = row.keys.toList();
            await _db.customStatement(
              'INSERT INTO ${_q(t.actualTableName)} (${cols.map(_q).join(', ')}) '
              'VALUES (${List.filled(cols.length, '?').join(', ')})',
              [for (final c in cols) _sqlValue(row[c])],
            );
          }
        }
        if (exported.isNotEmpty) {
          final kept = {
            for (final r in await _db.customSelect('SELECT id FROM body_measurements').get()) r.read<String>('id'),
          };
          final now = clock.now().ms;
          await _db.batch((b) => b.insertAll(_db.healthDeletions, [
                for (final id in exported)
                  if (!kept.contains(id)) HealthDeletionsCompanion.insert(clientRecordId: id, deletedAt: now),
              ], mode: InsertMode.insertOrReplace));
        }
        final broken = await _db.customSelect('PRAGMA foreign_key_check').get();
        if (broken.isNotEmpty) {
          final first = broken.first.data;
          throw BackupException(BackupProblem.integrity, '${first['table']} → ${first['parent']}');
        }
      });
    } on BackupException {
      rethrow;
    } catch (e) {
      // CHECK and NOT NULL failures, or a deferred foreign key failing at commit.
      throw BackupException(BackupProblem.integrity, '$e');
    } finally {
      _db.markTablesUpdated(tables);
    }
    // An older backup carries an older dataset: bring the library up to the bundled one.
    await DatasetSeeder(_db, clock: clock).seedIfNeeded(await loadDataset());
    await ensureBuiltinRows(_db, nowMs: clock.now().ms);
    return copy;
  }

  Future<File?> _safetyCopy() async {
    final location = this.location;
    if (location == null) return null;
    final dir = location.backups..createSync(recursive: true);
    final stamp = clock.now().toUtc().toIso8601String().replaceAll(RegExp('[^0-9]'), '').substring(0, 14);
    final file = File(p.join(dir.path, 'pre-restore-$stamp.sqlite'));
    if (file.existsSync()) file.deleteSync();
    // A consistent snapshot of the live database, WAL included, without closing it.
    await _db.customStatement('VACUUM INTO ?', [file.path]);
    final old = dir
        .listSync()
        .whereType<File>()
        .where((f) => p.basename(f.path).startsWith('pre-restore-'))
        .toList()
      ..sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));
    for (final f in old.skip(3)) {
      f.deleteSync();
    }
    return file;
  }
}

String _q(String identifier) => '"${identifier.replaceAll('"', '""')}"';

Object? _sqlValue(Object? v) => v is bool ? (v ? 1 : 0) : v;
