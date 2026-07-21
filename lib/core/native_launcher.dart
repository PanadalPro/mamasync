import 'dart:io';

/// Opens a file with whatever application the OS associates with its
/// extension (Excel, Preview, ...).
class NativeLauncher {
  NativeLauncher._();

  static Future<void> open(File file) async {
    if (Platform.isMacOS) {
      await Process.run('open', [file.path]);
    } else if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', file.path]);
    } else {
      throw UnsupportedError('${Platform.operatingSystem} is not supported.');
    }
  }

  /// Best-effort: marks [file] read-only at the filesystem level so the
  /// native app (and the user) gets a clear signal this is a historical
  /// version, not the live document. Failures are ignored.
  static Future<void> markReadOnly(File file) async {
    try {
      if (Platform.isWindows) {
        await Process.run('attrib', ['+R', file.path]);
      } else {
        await Process.run('chmod', ['444', file.path]);
      }
    } catch (_) {
      // Non-critical: the file still isn't tracked, only its OS-level
      // read-only flag failed to apply.
    }
  }
}
