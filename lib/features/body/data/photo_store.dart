import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/utils/ids.dart';

/// Progress photo files, in the app's private storage (D17). Only file names go in the database,
/// so the folder can move (a restore, a new phone) without rewriting rows.
class PhotoStore {
  PhotoStore(this.directory);

  final Directory directory;

  static final _safeName = RegExp(r'^[A-Za-z0-9_-]{1,64}\.(jpg|jpeg|png|webp|heic)$');

  /// True for names this store would create: no folders, no dots beyond the extension. Used to
  /// refuse odd entries in a backup archive.
  static bool isSafeName(String name) => _safeName.hasMatch(name);

  File file(String fileName) {
    if (!isSafeName(fileName)) throw ArgumentError.value(fileName, 'fileName');
    return File(p.join(directory.path, fileName));
  }

  /// Copies [source] in under a new name and returns that name.
  Future<String> importFile(String source) async {
    directory.createSync(recursive: true);
    var ext = p.extension(source).toLowerCase().replaceFirst('.', '');
    if (!['jpg', 'jpeg', 'png', 'webp', 'heic'].contains(ext)) ext = 'jpg';
    final name = '${newId()}.$ext';
    await File(source).copy(p.join(directory.path, name));
    return name;
  }

  Future<void> delete(String fileName) async {
    final f = file(fileName);
    if (f.existsSync()) await f.delete();
  }

  /// Every file name in the folder.
  List<String> list() {
    if (!directory.existsSync()) return const [];
    return [
      for (final e in directory.listSync())
        if (e is File && isSafeName(p.basename(e.path))) p.basename(e.path),
    ]..sort();
  }

  /// A sibling folder for photos coming in from a backup, before they replace these.
  Directory get stagingDirectory => Directory('${directory.path}-incoming');

  /// Replaces every photo with the contents of [staged] (normally [stagingDirectory]), which is
  /// moved into place. The old folder is deleted only after the new one is in place.
  void replaceWith(Directory staged) {
    final old = Directory('${directory.path}-old');
    if (old.existsSync()) old.deleteSync(recursive: true);
    if (directory.existsSync()) directory.renameSync(old.path);
    if (staged.existsSync()) {
      staged.renameSync(directory.path);
    } else {
      directory.createSync(recursive: true);
    }
    if (old.existsSync()) old.deleteSync(recursive: true);
  }
}
