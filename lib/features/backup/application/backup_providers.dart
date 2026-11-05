import 'dart:io';

import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/database/seed/dataset_seeder.dart';
import '../../../app/providers.dart';
import '../../../core/time/clock.dart';
import '../../body/data/photo_store.dart';
import '../data/backup_archive.dart';
import '../data/backup_service.dart';
import '../domain/backup.dart';

/// Getting a backup file out of the app and back in. Behind an interface so tests and previews
/// never open a system sheet.
abstract interface class BackupFiles {
  /// A new, empty file to write an export to, named [fileName]. Earlier exports are removed.
  Future<File> exportFile(String fileName);

  /// Hands the zip to the system share sheet (save to Files, Drive, email…).
  Future<void> share(File zip);

  /// Lets the user pick a backup zip and returns its path. Null when they cancel.
  Future<String?> pick();
}

class PlatformBackupFiles implements BackupFiles {
  const PlatformBackupFiles();

  @override
  Future<File> exportFile(String fileName) async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'backups'))..createSync(recursive: true);
    // Only the newest export is kept in the cache.
    for (final old in dir.listSync().whereType<File>()) {
      old.deleteSync();
    }
    return File(p.join(dir.path, fileName));
  }

  @override
  Future<void> share(File zip) async {
    final name = p.basename(zip.path);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(zip.path, mimeType: 'application/zip', name: name)],
        title: name,
      ),
    );
  }

  @override
  Future<String?> pick() async {
    final files = await fp.FilePicker.pickFiles(type: fp.FileType.custom, allowedExtensions: const ['zip']);
    if (files.isEmpty) return null;
    final path = files.first.path;
    if (path != null) return path;
    // Not on local disk (some document providers): copy it into the cache first.
    final copy = File(p.join((await getTemporaryDirectory()).path, 'import.zip'));
    await copy.writeAsBytes(await files.first.readAsBytes(), flush: true);
    return copy.path;
  }
}

final backupFilesProvider = Provider<BackupFiles>((ref) => const PlatformBackupFiles());

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
    loadDataset: () => DatasetSeeder.loadBundled(rootBundle),
    location: ref.watch(databaseLocationProvider),
  ),
);

/// A checked backup waiting for the user to confirm. Holds the zip open for its photos.
class PendingRestore {
  PendingRestore._(this.data, this._archive);

  final BackupData data;
  final OpenedBackup _archive;

  int get photoCount => _archive.photoNames.length;

  /// Call when the user cancels.
  Future<void> discard() => _archive.close();
}

/// The backup flows the Settings screen drives.
class BackupController {
  BackupController(this._service, this._files, this._photos);

  final BackupService _service;
  final BackupFiles _files;

  /// Null in tests that don't use photos; then photos are neither exported nor restored.
  final PhotoStore? _photos;

  /// Writes everything, photos included, to a zip and opens the share sheet.
  Future<void> exportAndShare() async {
    final data = await _service.exportData();
    final out = await _files.exportFile(_service.fileName());
    await BackupArchive.write(out, BackupService.encode(data), photos: _photoFiles(data));
    await _files.share(out);
  }

  /// The photo files the exported rows refer to and that exist on disk.
  List<File> _photoFiles(Map<String, Object?> data) {
    final store = _photos;
    if (store == null) return const [];
    final rows = ((data['tables']! as Map<String, Object?>)['progress_photos'] as List?) ?? const [];
    return [
      for (final r in rows.cast<Map<String, Object?>>())
        if (r['file_name'] case final String name when PhotoStore.isSafeName(name) && store.file(name).existsSync())
          store.file(name),
    ];
  }

  /// Lets the user pick a file and checks it. Returns null when they cancel; throws
  /// [BackupException] when the file can't be used. Nothing is changed yet.
  Future<PendingRestore?> pickAndValidate() async {
    final path = await _files.pick();
    if (path == null) return null;
    return open(path);
  }

  /// Opens and checks the backup at [path] without changing anything.
  PendingRestore open(String path) {
    final archive = BackupArchive.open(path);
    try {
      return PendingRestore._(_service.validate(archive.data), archive);
    } catch (_) {
      archive.close();
      rethrow;
    }
  }

  /// Replaces all data with the backup, after saving the current database aside. Photos are
  /// unpacked first and swapped in only once the database restore has committed, so a failed
  /// restore leaves both the data and the photos as they were.
  Future<void> restore(PendingRestore pending) async {
    final store = _photos;
    final staging = store?.stagingDirectory;
    try {
      if (staging != null) {
        if (staging.existsSync()) staging.deleteSync(recursive: true);
        pending._archive.extractPhotos(staging);
      }
      await _service.restore(pending.data);
      if (store != null && staging != null) store.replaceWith(staging);
    } finally {
      if (staging != null && staging.existsSync()) staging.deleteSync(recursive: true);
      await pending.discard();
    }
  }
}

final backupControllerProvider = Provider<BackupController>(
  (ref) =>
      BackupController(ref.watch(backupServiceProvider), ref.watch(backupFilesProvider), ref.watch(photoStoreProvider)),
);
