import 'open_document.dart';
import 'protected_file.dart';
import 'workspace.dart';

/// A document currently open in the app: its `.mms` package plus the live
/// workspace being edited.
class DocumentSession {
  final OpenDocument document;
  final Workspace workspace;

  DocumentSession({required this.document, required this.workspace});

  String get displayName {
    return ProtectedFile.fromPackagePath(
      document.packagePath.path,
      document.manifest.originalExtension,
    ).fullName;
  }

  Future<void> dispose() => workspace.dispose();
}
