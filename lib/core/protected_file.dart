import 'package:path/path.dart' as p;

/// The name the user sees for the original document (e.g. "Agenda.xlsx"),
/// split into its parts.
///
/// This is never persisted: the `.mms` package can be renamed freely in
/// Finder/Explorer, so the file name is always derived from the package
/// path at runtime, not stored in `document.json`.
class ProtectedFile {
  final String fileName;
  final String extension;

  const ProtectedFile({required this.fileName, required this.extension});

  /// Derives the display name from a `.mms` package path and the original
  /// extension recorded in the document manifest.
  ///
  /// `basenameWithoutExtension` only strips the `.mms` suffix, so
  /// "test.txt.mms" yields "test.txt" here; the original extension is
  /// stripped separately so [fileName] never itself contains it.
  factory ProtectedFile.fromPackagePath(String packagePath, String extension) {
    final nameWithoutPackageExtension = p.basenameWithoutExtension(packagePath);
    final suffix = '.$extension';

    final fileName =
        extension.isNotEmpty && nameWithoutPackageExtension.endsWith(suffix)
        ? nameWithoutPackageExtension.substring(
            0,
            nameWithoutPackageExtension.length - suffix.length,
          )
        : nameWithoutPackageExtension;

    return ProtectedFile(fileName: fileName, extension: extension);
  }

  String get fullName {
    if (extension.isEmpty || fileName.endsWith('.$extension')) {
      return fileName;
    }
    return '$fileName.$extension';
  }
}
