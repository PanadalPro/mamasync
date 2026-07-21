import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'backup_policy.dart';
import 'commit.dart';
import 'document_session_manager.dart';
import 'identity.dart';
import 'native_launcher.dart';
import 'open_document.dart';
import 'protected_file.dart';
import 'uuid7.dart';
import 'windows_shell_icon_cache.dart';

/// The ways a user manages protection from the settings window: protect a
/// plain file, remove protection from a `.mms`, open an old version
/// read-only, recover an old version as the new head, or configure how many
/// versions it keeps.
class ProtectionService {
  ProtectionService(this._sessions);

  final DocumentSessionManager _sessions;

  /// Converts [originalFile] into a `.mms` package next to it (e.g.
  /// `Agenda.xlsx` -> `Agenda.xlsx.mms`), with its current content as the
  /// root commit, then removes the original file.
  Future<Directory> protect(File originalFile) async {
    final packagePath = Directory('${originalFile.path}.mms');
    final extension = p.extension(originalFile.path).replaceFirst('.', '');

    final document = await OpenDocument.create(
      packagePath,
      originalExtension: extension,
      initialContent: await originalFile.readAsBytes(),
      author: Identity.author,
      device: Identity.device,
    );

    await WindowsShellIconCache.ensureFor(document, originalFile);
    await originalFile.delete();

    return packagePath;
  }

  /// Converts [packagePath] back into a plain file holding only its most
  /// recent version; every other version is discarded along with the
  /// package. Refuses to run while there is an unresolved conflict.
  Future<File> unprotect(Directory packagePath) async {
    final document = await OpenDocument.open(packagePath);

    await _sessions.closeSession(document.manifest.documentId.toString());

    final graph = await document.loadGraph();
    if (graph.hasConflict) {
      throw StateError(
        'This document has unresolved versions. Resolve them first.',
      );
    }

    final head = graph.heads.single;
    final bytes = await document.objectStore.read(head.commitId);
    final protectedFile = ProtectedFile.fromPackagePath(
      packagePath.path,
      document.manifest.originalExtension,
    );

    final restoredFile = File(
      p.join(packagePath.parent.path, protectedFile.fullName),
    );
    await restoredFile.writeAsBytes(bytes);
    await packagePath.delete(recursive: true);

    return restoredFile;
  }

  /// Every still-restorable version of [document], most recent first.
  ///
  /// A commit whose content backup pruning discarded is left out: its place
  /// in the history graph survives (so the current version is still
  /// correctly computed), but there's nothing left to open or recover.
  Future<List<Commit>> listVersions(OpenDocument document) async {
    final graph = await document.loadGraph();
    final available = await Future.wait(
      graph.commits.map((commit) async {
        return (await document.objectStore.exists(commit.commitId))
            ? commit
            : null;
      }),
    );

    final commits = available.whereType<Commit>().toList();
    commits.sort((a, b) => b.commitId.compareTo(a.commitId));
    return commits;
  }

  /// Opens [commitId]'s content in the default app without tracking it:
  /// no workspace, no watchdog, no commits triggered by saving it. The copy
  /// is marked read-only at the filesystem level as a safety net.
  Future<File> openVersionReadOnly(
    OpenDocument document,
    UUID7 commitId,
  ) async {
    final bytes = await document.objectStore.read(commitId);
    final protectedFile = ProtectedFile.fromPackagePath(
      document.packagePath.path,
      document.manifest.originalExtension,
    );

    final previewDirectory = Directory(
      p.join(
        (await _previewsRoot()).path,
        document.manifest.documentId.toString(),
        commitId.toString(),
      ),
    );
    await previewDirectory.create(recursive: true);

    final file = File(p.join(previewDirectory.path, protectedFile.fullName));
    await file.writeAsBytes(bytes);
    await NativeLauncher.markReadOnly(file);
    await NativeLauncher.open(file);

    return file;
  }

  /// Makes [commitId]'s content the new head by appending a new commit with
  /// that content, without touching or deleting any existing commit.
  Future<Commit> recoverVersion(OpenDocument document, UUID7 commitId) {
    return document.restore(
      commitId,
      author: Identity.author,
      device: Identity.device,
    );
  }

  Future<BackupPolicy> getBackupPolicy(OpenDocument document) {
    return document.backupPolicyStore.load();
  }

  /// Saves [policy] and immediately re-prunes so a stricter limit takes
  /// effect right away instead of waiting for the next commit.
  Future<void> setBackupPolicy(
    OpenDocument document,
    BackupPolicy policy,
  ) async {
    await document.backupPolicyStore.save(policy);
    await document.prune();
  }

  Future<Directory> _previewsRoot() async {
    final supportDirectory = await getApplicationSupportDirectory();
    return Directory(p.join(supportDirectory.path, 'previews'));
  }
}
