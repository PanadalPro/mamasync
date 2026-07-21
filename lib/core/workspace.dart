import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'identity.dart';
import 'native_launcher.dart';
import 'open_document.dart';
import 'protected_file.dart';
import 'uuid7.dart';

/// The editable temp copy of a protected document.
///
/// Excel (and friends) only ever edit this file, never the `.mms` package.
/// A [Directory.watch] subscription with a debounce watches for a save to
/// settle before hashing and committing it: some apps save by deleting and
/// recreating the file rather than overwriting it in place, which briefly
/// makes the file disappear and fires several filesystem events for a
/// single save.
class Workspace {
  static const _stableSaveDelay = Duration(seconds: 1);

  final OpenDocument document;
  final Directory directory;
  final File file;

  UUID7 _baseCommitId;
  String _lastCommittedHash;

  StreamSubscription<FileSystemEvent>? _subscription;
  Timer? _debounce;

  Workspace._({
    required this.document,
    required this.directory,
    required this.file,
    required UUID7 baseCommitId,
    required String baseHash,
  }) : _baseCommitId = baseCommitId,
       _lastCommittedHash = baseHash;

  /// Copies the current head's content into a fresh workspace file and
  /// starts watching it for stable saves. The document must not have an
  /// unresolved conflict.
  static Future<Workspace> openFor(OpenDocument document) async {
    final graph = await document.loadGraph();
    if (graph.hasConflict) {
      throw StateError(
        'Cannot open a workspace while ${document.manifest.documentId} has a conflict.',
      );
    }
    if (graph.heads.isEmpty) {
      throw StateError(
        'Document ${document.manifest.documentId} has no commits yet.',
      );
    }

    final head = graph.heads.single;
    final bytes = await document.objectStore.read(head.commitId);

    final protectedFile = ProtectedFile.fromPackagePath(
      document.packagePath.path,
      document.manifest.originalExtension,
    );

    final supportDirectory = await getApplicationSupportDirectory();
    final workspaceDirectory = Directory(
      p.join(
        supportDirectory.path,
        'workspaces',
        document.manifest.documentId.toString(),
      ),
    );
    await workspaceDirectory.create(recursive: true);

    final file = File(p.join(workspaceDirectory.path, protectedFile.fullName));
    await file.writeAsBytes(bytes);

    final workspace = Workspace._(
      document: document,
      directory: workspaceDirectory,
      file: file,
      baseCommitId: head.commitId,
      baseHash: head.hash,
    );
    workspace._startWatching();

    return workspace;
  }

  Future<void> launchInDefaultApplication() => NativeLauncher.open(file);

  void _startWatching() {
    _subscription = directory.watch().listen((event) {
      if (p.equals(event.path, file.path)) {
        _scheduleStableSaveCheck();
      }
    });
  }

  void _scheduleStableSaveCheck() {
    _debounce?.cancel();
    _debounce = Timer(_stableSaveDelay, _commitIfChanged);
  }

  Future<void> _commitIfChanged() async {
    if (!await file.exists()) {
      // Mid atomic-save (delete + recreate): wait for the recreate event.
      return;
    }

    final bytes = await file.readAsBytes();
    final hash = sha256.convert(bytes).toString();
    if (hash == _lastCommittedHash) {
      return;
    }

    final commit = await document.commitBytes(
      bytes,
      parentCommitIds: [_baseCommitId],
      author: Identity.author,
      device: Identity.device,
    );

    _baseCommitId = commit.commitId;
    _lastCommittedHash = hash;
  }

  /// Stops watching. Flushes a stable save first (a no-op if the last
  /// change was already committed), so closing the workspace never drops
  /// what's already on disk. It cannot protect a save made after this.
  Future<void> dispose() async {
    _debounce?.cancel();
    await _subscription?.cancel();
    await _commitIfChanged();
  }
}
