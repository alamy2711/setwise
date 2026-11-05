import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

import '../../body/data/photo_store.dart';
import '../domain/backup.dart';

/// Packs and unpacks the backup zip: `data.json` and `photos/<name>` (D11, D17).
///
/// Zips are streamed to and from files, so years of progress photos never have to fit in memory.
abstract final class BackupArchive {
  /// Writes a zip to [out] holding [dataJson] as data.json and each of [photos] under photos/.
  /// Photos are stored, not compressed: JPEGs don't shrink further.
  static Future<void> write(File out, String dataJson, {List<File> photos = const []}) async {
    final encoder = ZipFileEncoder()..create(out.path);
    try {
      encoder.addArchiveFile(ArchiveFile.string(backupDataFile, dataJson));
      for (final f in photos) {
        await encoder.addFile(f, '$backupPhotosDir${p.basename(f.path)}', ZipFileEncoder.store);
      }
    } finally {
      await encoder.close();
    }
  }

  /// Zips [dataJson] in memory, without photos. For tests and small exports.
  static Uint8List pack(String dataJson) {
    final archive = Archive()..addFile(ArchiveFile.string(backupDataFile, dataJson));
    return ZipEncoder().encodeBytes(archive);
  }

  /// Reads data.json from an in-memory zip, or throws [BackupException].
  static Map<String, Object?> unpack(List<int> zipBytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes, verify: true);
    } catch (e) {
      throw BackupException(BackupProblem.unreadable, '$e');
    }
    return _data(archive);
  }

  /// Opens the zip at [path] and reads data.json. Photo entries are read later, by
  /// [OpenedBackup.extractPhotos]. Throws [BackupException] when the file can't be used.
  static OpenedBackup open(String path) {
    final InputFileStream input;
    final Archive archive;
    try {
      input = InputFileStream(path);
    } catch (e) {
      throw BackupException(BackupProblem.unreadable, '$e');
    }
    try {
      archive = ZipDecoder().decodeStream(input, verify: true);
    } catch (e) {
      input.closeSync();
      throw BackupException(BackupProblem.unreadable, '$e');
    }
    try {
      final data = _data(archive);
      final photos = <String, ArchiveFile>{};
      for (final f in archive.files) {
        if (!f.isFile || !f.name.startsWith(backupPhotosDir)) continue;
        final name = f.name.substring(backupPhotosDir.length);
        // Anything that isn't a plain photo name (folders, "..", odd characters) is refused.
        if (!PhotoStore.isSafeName(name)) throw BackupException(BackupProblem.malformed, f.name);
        photos[name] = f;
      }
      return OpenedBackup._(data, photos, input);
    } catch (_) {
      input.closeSync();
      rethrow;
    }
  }

  static Map<String, Object?> _data(Archive archive) {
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

/// A backup zip open for reading. Close it when done.
class OpenedBackup {
  OpenedBackup._(this.data, this._photos, this._input);

  final Map<String, Object?> data;
  final Map<String, ArchiveFile> _photos;
  final InputFileStream _input;

  /// Photo file names in the archive.
  Set<String> get photoNames => _photos.keys.toSet();

  /// Writes every photo into [directory], which is created if needed.
  void extractPhotos(Directory directory) {
    directory.createSync(recursive: true);
    for (final MapEntry(key: name, value: entry) in _photos.entries) {
      final out = OutputFileStream(p.join(directory.path, name));
      try {
        entry.writeContent(out);
      } finally {
        out.closeSync();
      }
    }
  }

  Future<void> close() => _input.close();
}
