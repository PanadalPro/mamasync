import 'dart:io';

import 'document_session.dart';
import 'open_document.dart';
import 'workspace.dart';
import 'windows_shell_icon_cache.dart';

/// Tracks every document currently open in the app, keyed by document id so
/// double-clicking an already-open `.mms` just refocuses it instead of
/// spawning a second workspace watching the same package.
class DocumentSessionManager {
  final Map<String, DocumentSession> _sessionsByDocumentId = {};

  List<DocumentSession> get sessions =>
      List.unmodifiable(_sessionsByDocumentId.values);

  Future<DocumentSession> openPackage(String packagePath) async {
    final document = await OpenDocument.open(Directory(packagePath));
    final documentId = document.manifest.documentId.toString();

    final existing = _sessionsByDocumentId[documentId];
    if (existing != null) {
      await existing.workspace.launchInDefaultApplication();
      return existing;
    }

    final workspace = await Workspace.openFor(document);
    await WindowsShellIconCache.ensureFor(document, workspace.file);
    final session = DocumentSession(document: document, workspace: workspace);
    _sessionsByDocumentId[documentId] = session;

    await workspace.launchInDefaultApplication();

    return session;
  }

  /// Stops tracking and watching the document identified by [documentId],
  /// if it currently has a live session. Used before an operation that
  /// removes or replaces the `.mms` package out from under its workspace.
  Future<void> closeSession(String documentId) async {
    final session = _sessionsByDocumentId.remove(documentId);
    await session?.dispose();
  }

  Future<void> disposeAll() async {
    await Future.wait(
      _sessionsByDocumentId.values.map((session) => session.dispose()),
    );
    _sessionsByDocumentId.clear();
  }
}
