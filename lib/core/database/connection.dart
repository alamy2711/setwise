import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'app_database.dart';

/// Where the database and its safety copies live.
class DatabaseLocation {
  const DatabaseLocation(this.directory);

  final Directory directory;

  File get file => File(p.join(directory.path, 'setwise.sqlite'));
  Directory get backups => Directory(p.join(directory.path, 'backups'));

  static Future<DatabaseLocation> resolve() async {
    // SQLite needs a writable temp directory on Android for large sorts and VACUUM.
    sqlite3.tempDirectory = (await getTemporaryDirectory()).path;
    return DatabaseLocation(await getApplicationSupportDirectory());
  }
}

/// Opens the on-device database. WAL keeps the UI isolate's reads off the writer's lock.
QueryExecutor openDatabaseFile(File file) {
  return NativeDatabase.createInBackground(
    file,
    setup: (db) {
      db.execute('PRAGMA journal_mode = WAL');
      db.execute('PRAGMA synchronous = NORMAL');
    },
  );
}

/// Before a schema upgrade, copies the database to `backups/pre-migration-v<N>.sqlite` and keeps
/// the newest three copies (DATABASE.md, "Migrations and integrity"). Returns the copy, if any.
Future<File?> copyAsideBeforeMigration(DatabaseLocation location) async {
  final file = location.file;
  if (!file.existsSync()) return null;
  // Opening and closing a plain connection checkpoints the WAL into the main file.
  final raw = sqlite3.open(file.path);
  final int version;
  try {
    version = raw.select('PRAGMA user_version').first.values.first! as int;
  } finally {
    raw.close();
  }
  if (version == 0 || version >= AppDatabase.currentSchemaVersion) return null;

  final dir = location.backups..createSync(recursive: true);
  final copy = file.copySync(p.join(dir.path, 'pre-migration-v$version.sqlite'));
  final old = dir.listSync().whereType<File>().where((f) => p.basename(f.path).startsWith('pre-migration-')).toList()
    ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
  for (final f in old.skip(3)) {
    f.deleteSync();
  }
  return copy;
}
