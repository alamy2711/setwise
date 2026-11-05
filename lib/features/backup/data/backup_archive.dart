import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../domain/backup.dart';

/// Packs and unpacks the backup zip. Pure: no file system, so it is tested directly.
abstract final class BackupArchive {
  /// Zips [dataJson] as data.json. The photos/ folder is reserved for progress photos (Phase 4).
  static Uint8List pack(String dataJson) {
    final archive = Archive()..addFile(ArchiveFile.string(backupDataFile, dataJson));
    return ZipEncoder().encodeBytes(archive);
  }

  /// Returns the decoded data.json, or throws [BackupException].
  static Map<String, Object?> unpack(List<int> zipBytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes, verify: true);
    } catch (e) {
      throw BackupException(BackupProblem.unreadable, '$e');
    }
    final file = archive.findFile(backupDataFile);
    if (file == null || !file.isFile) throw const BackupException(BackupProblem.missingData);
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(file.content));
    } catch (e) {
      throw BackupException(BackupProblem.malformed, '$e');
    }
    if (decoded is! Map<String, Object?>) throw const BackupException(BackupProblem.malformed, 'not an object');
    return decoded;
  }
}
