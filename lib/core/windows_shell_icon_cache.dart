import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import 'document_open_channel.dart';
import 'open_document.dart';
import 'shell_metadata.dart';
import 'windows_icon_format.dart';

/// Machine-local, disposable Windows Explorer icons for `.mms` packages.
///
/// Nothing in document state depends on this cache. It is deliberately kept
/// outside the synchronized package because file associations vary by machine.
class WindowsShellIconCache {
  WindowsShellIconCache._();

  static const _badgeAssetPath =
      'macos/ThumbnailExtension/Assets.xcassets/BadgeIcon.imageset/BadgeIcon.png';

  static const _createCompositeIconScript = r'''
Add-Type -AssemblyName System.Drawing

$sourceIcon = [System.Drawing.Icon]::ExtractAssociatedIcon($env:MAMASYNC_ICON_SOURCE)
$badgeImage = [System.Drawing.Image]::FromFile($env:MAMASYNC_BADGE_SOURCE)
if (($null -eq $sourceIcon) -or ($null -eq $badgeImage)) { exit 2 }

$canvasSize = 256
$badgeSize = 96
$badgeOffset = $canvasSize - $badgeSize
$bitmap = [System.Drawing.Bitmap]::new(
    $canvasSize,
    $canvasSize,
    [System.Drawing.Imaging.PixelFormat]::Format32bppArgb
)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$stream = New-Object System.IO.MemoryStream
try {
    $graphics.Clear([System.Drawing.Color]::Transparent)
    $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
    $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $graphics.DrawIcon(
        $sourceIcon,
        [System.Drawing.Rectangle]::new(0, 0, $canvasSize, $canvasSize)
    )
    $graphics.DrawImage(
        $badgeImage,
        [System.Drawing.Rectangle]::new(
            $badgeOffset,
            $badgeOffset,
            $badgeSize,
            $badgeSize
        )
    )

    $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
    [Console]::Out.Write([Convert]::ToBase64String($stream.ToArray()))
}
finally {
    $stream.Dispose()
    $graphics.Dispose()
    $bitmap.Dispose()
    $badgeImage.Dispose()
    $sourceIcon.Dispose()
}
''';

  static Future<void> ensureFor(OpenDocument document, File sourceFile) async {
    if (!Platform.isWindows) {
      return;
    }

    try {
      await ShellMetadata.activateForWindows(document.packagePath);

      final localAppData = Platform.environment['LOCALAPPDATA'];
      if (localAppData == null || localAppData.isEmpty) {
        return;
      }

      final cacheDirectory = Directory(
        p.join(localAppData, 'MamaSync', 'ShellIcons'),
      );
      final iconFile = File(
        p.join(cacheDirectory.path, '${document.manifest.documentId}.ico'),
      );

      final iconExists = await iconFile.exists();
      final hasCurrentFormat =
          iconExists &&
          WindowsIconFormat.hasPngPayload(await iconFile.readAsBytes());
      if (!hasCurrentFormat) {
        if (iconExists) {
          await iconFile.delete();
        }

        final badgeFile = File(
          p.join(
            p.dirname(Platform.resolvedExecutable),
            'data',
            'flutter_assets',
            _badgeAssetPath,
          ),
        );
        final bytes = await _createCompositeIcon(sourceFile, badgeFile);
        if (bytes != null) {
          await cacheDirectory.create(recursive: true);
          await iconFile.writeAsBytes(bytes, flush: true);
        }
      }

      await DocumentOpenChannel.refreshShellItem(document.packagePath.path);
    } catch (_) {
      // Explorer presentation must never block document protection or opening.
    }
  }

  static Future<Uint8List?> _createCompositeIcon(
    File sourceFile,
    File badgeFile,
  ) async {
    if (!await badgeFile.exists()) {
      return null;
    }

    final result = await Process.run(
      'powershell.exe',
      [
        '-NoLogo',
        '-NoProfile',
        '-NonInteractive',
        '-Command',
        _createCompositeIconScript,
      ],
      environment: {
        'MAMASYNC_ICON_SOURCE': sourceFile.absolute.path,
        'MAMASYNC_BADGE_SOURCE': badgeFile.absolute.path,
      },
    );
    if (result.exitCode != 0) {
      return null;
    }

    final pngBytes = base64Decode((result.stdout as String).trim());
    if (pngBytes.length < 8 ||
        pngBytes[0] != 0x89 ||
        pngBytes[1] != 0x50 ||
        pngBytes[2] != 0x4e ||
        pngBytes[3] != 0x47 ||
        pngBytes[4] != 0x0d ||
        pngBytes[5] != 0x0a ||
        pngBytes[6] != 0x1a ||
        pngBytes[7] != 0x0a) {
      return null;
    }
    return WindowsIconFormat.fromPng(pngBytes);
  }
}
