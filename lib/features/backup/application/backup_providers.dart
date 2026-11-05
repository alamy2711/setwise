import 'dart:io';

import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/database/seed/dataset_seeder.dart';
import '../../../core/time/clock.dart';
import '../data/backup_archive.dart';
import '../data/backup_service.dart';
import '../domain/backup.dart';

/// Getting a backup file out of the app and back in. Behind an interface so tests and previews
/// never open a system sheet.
abstract interface class BackupFiles {
  /// Hands the zip to the system share sheet (save to Files, Drive, email…).
  Future<void> share(Uint8List zip, String fileName);

  /// Lets the user pick a backup zip. Null when they cancel.
  Future<List<int>?> pick();
}

class PlatformBackupFiles implements BackupFiles {
  const PlatformBackupFiles();

  @override
  Future<void> share(Uint8List zip, String fileName) async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'backups'))..createSync(recursive: true);
    // Only the newest export is kept in the cache.
    for (final old in dir.listSync().whereType<File>()) {
      old.deleteSync();
    }
    final file = File(p.join(dir.path, fileName))..writeAsBytesSync(zip, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'application/zip', name: fileName)], title: fileName),
    );
  }

  @override
  Future<List<int>?> pick() async {
    final files = await fp.FilePicker.pickFiles(type: fp.FileType.custom, allowedExtensions: const ['zip']);
    if (files.isEmpty) return null;
    return files.first.readAsBytes();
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

/// The backup flows the Settings screen drives.
class BackupController {
  BackupController(this._service, this._files);

  final BackupService _service;
  final BackupFiles _files;

  /// Exports everything and opens the share sheet.
  Future<void> exportAndShare() async {
    final zip = BackupArchive.pack(BackupService.encode(await _service.exportData()));
    await _files.share(zip, _service.fileName());
  }

  /// Lets the user pick a file and checks it. Returns null when they cancel; throws
  /// [BackupException] when the file can't be used. Nothing is changed yet.
  Future<BackupData?> pickAndValidate() async {
    final bytes = await _files.pick();
    if (bytes == null) return null;
    return _service.validate(BackupArchive.unpack(bytes));
  }

  /// Replaces all data with [data], after saving the current database aside.
  Future<void> restore(BackupData data) => _service.restore(data);
}

final backupControllerProvider = Provider<BackupController>(
  (ref) => BackupController(ref.watch(backupServiceProvider), ref.watch(backupFilesProvider)),
);
