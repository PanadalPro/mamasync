import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import 'uuid7.dart';

/// Reads and writes the immutable content blobs under `objects/<commitId>`
/// inside a `.mms` package. One object per commit; objects are never
/// modified once written, though backup pruning may delete one entirely
/// (its commit metadata survives regardless, in the commits/ directory).
class ObjectStore {
  final Directory objectsDirectory;

  ObjectStore(Directory packagePath)
    : objectsDirectory = Directory(p.join(packagePath.path, 'objects'));

  Future<void> write(UUID7 commitId, Uint8List bytes) async {
    await objectsDirectory.create(recursive: true);
    await File(
      p.join(objectsDirectory.path, commitId.toString()),
    ).writeAsBytes(bytes);
  }

  Future<Uint8List> read(UUID7 commitId) {
    return File(
      p.join(objectsDirectory.path, commitId.toString()),
    ).readAsBytes();
  }

  Future<bool> exists(UUID7 commitId) {
    return File(p.join(objectsDirectory.path, commitId.toString())).exists();
  }

  Future<void> delete(UUID7 commitId) async {
    final file = File(p.join(objectsDirectory.path, commitId.toString()));
    if (await file.exists()) {
      await file.delete();
    }
  }
}
