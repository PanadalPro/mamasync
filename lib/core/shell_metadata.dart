import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Non-authoritative operating-system presentation metadata for an `.mms`
/// package.
///
/// This file is created once with the package and is never read by MamaSync.
/// Losing it can only remove Windows Explorer integration; it cannot affect
/// document identity, history, heads, or conflicts.
class ShellMetadata {
  ShellMetadata._();

  static const fileName = 'desktop.ini';
  static const directoryClass = 'MamaSync.Document';
  static const windowsIconCacheDirectory =
      r'%LOCALAPPDATA%\MamaSync\ShellIcons';

  static String contentsFor(String documentId) =>
      '[.ShellClassInfo]\r\n'
      'DirectoryClass=$directoryClass\r\n'
      'IconResource=$windowsIconCacheDirectory\\$documentId.ico,0\r\n';

  static Future<void> createFor(
    Directory packagePath, {
    required String documentId,
  }) async {
    final file = File(p.join(packagePath.path, fileName));
    if (await file.exists()) {
      throw FileSystemException(
        'Refusing to modify existing shell metadata.',
        file.path,
      );
    }

    await file.writeAsBytes(_utf16Le(contentsFor(documentId)), flush: true);

    if (!Platform.isWindows) {
      return;
    }

    // Windows only honors desktop.ini folder customization when the metadata
    // is hidden/system and the directory has its read-only customization bit.
    // These attributes are presentation only and are never consulted by core.
    await Process.run('attrib', ['+H', '+S', file.path]);
    await Process.run('attrib', ['+R', packagePath.path]);
  }

  /// Activates metadata that arrived from a filesystem without Windows
  /// attributes, for example a package originally created on macOS.
  static Future<void> activateForWindows(Directory packagePath) async {
    if (!Platform.isWindows) {
      return;
    }

    await Process.run('attrib', [
      '+H',
      '+S',
      p.join(packagePath.path, fileName),
    ]);
    await Process.run('attrib', ['+R', packagePath.path]);
  }

  static Uint8List _utf16Le(String value) {
    final bytes = BytesBuilder(copy: false)..add(const [0xFF, 0xFE]);
    for (final codeUnit in value.codeUnits) {
      bytes.add([codeUnit & 0xFF, codeUnit >> 8]);
    }
    return bytes.takeBytes();
  }
}
