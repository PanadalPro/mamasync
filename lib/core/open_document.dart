import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'backup_policy_store.dart';
import 'commit.dart';
import 'commit_graph.dart';
import 'commit_pruner.dart';
import 'commit_store.dart';
import 'document_manifest.dart';
import 'object_store.dart';
import 'shell_metadata.dart';
import 'uuid7.dart';

/// A `.mms` package, opened for reading and writing.
///
/// Ties together the manifest, the object store and the commit store, and
/// exposes the operations described by MamaSync's versioning model: commit,
/// restore (append, never rewind) and conflict resolution (merge commit
/// with two parents).
class OpenDocument {
  final Directory packagePath;
  final DocumentManifest manifest;
  final CommitStore commitStore;
  final ObjectStore objectStore;
  final BackupPolicyStore backupPolicyStore;

  OpenDocument._({
    required this.packagePath,
    required this.manifest,
    required this.commitStore,
    required this.objectStore,
    required this.backupPolicyStore,
  });

  static File _manifestFile(Directory packagePath) =>
      File(p.join(packagePath.path, 'document.json'));

  /// Creates a brand new `.mms` package at [packagePath] and its root
  /// commit from [initialContent].
  static Future<OpenDocument> create(
    Directory packagePath, {
    required String originalExtension,
    required Uint8List initialContent,
    required String author,
    required String device,
  }) async {
    if (await packagePath.exists()) {
      throw FileSystemException(
        'Refusing to modify an existing MamaSync package.',
        packagePath.path,
      );
    }
    await packagePath.create();

    final manifest = DocumentManifest(
      documentId: UUID7.generate(),
      createdAt: DateTime.now().toUtc(),
      originalExtension: originalExtension,
      formatVersion: 1,
    );
    await _manifestFile(
      packagePath,
    ).writeAsString(jsonEncode(manifest.toJson()));
    await ShellMetadata.createFor(
      packagePath,
      documentId: manifest.documentId.toString(),
    );

    final document = OpenDocument._(
      packagePath: packagePath,
      manifest: manifest,
      commitStore: CommitStore(packagePath),
      objectStore: ObjectStore(packagePath),
      backupPolicyStore: BackupPolicyStore(packagePath),
    );

    await document.commitBytes(
      initialContent,
      parentCommitIds: const [],
      author: author,
      device: device,
    );

    return document;
  }

  /// Opens an existing `.mms` package.
  static Future<OpenDocument> open(Directory packagePath) async {
    final contents = await _manifestFile(packagePath).readAsString();
    final manifest = DocumentManifest.fromJson(
      jsonDecode(contents) as Map<String, dynamic>,
    );

    return OpenDocument._(
      packagePath: packagePath,
      manifest: manifest,
      commitStore: CommitStore(packagePath),
      objectStore: ObjectStore(packagePath),
      backupPolicyStore: BackupPolicyStore(packagePath),
    );
  }

  Future<CommitGraph> loadGraph() async {
    return CommitGraph(await commitStore.loadAll());
  }

  /// Writes [bytes] as a new object and a new commit pointing to
  /// [parentCommitIds].
  Future<Commit> commitBytes(
    Uint8List bytes, {
    required List<UUID7> parentCommitIds,
    required String author,
    required String device,
  }) async {
    final commit = Commit.create(
      parentCommitIds: parentCommitIds,
      author: author,
      device: device,
      hash: sha256.convert(bytes).toString(),
      size: bytes.length,
    );

    await objectStore.write(commit.commitId, bytes);
    await commitStore.save(commit);
    await prune();

    return commit;
  }

  /// Applies the document's [BackupPolicy]: discards the *content* of
  /// whichever commits it no longer wants to keep. Safe to call any time: a
  /// no-op if pruning is disabled or nothing is due for removal.
  ///
  /// Only the object (the potentially large file content) is deleted —
  /// commit metadata is kept forever. Deleting a commit's metadata would
  /// leave its parent with no surviving child, which [CommitGraph.heads]
  /// would then misread as a new head (or even a conflict): a commit with
  /// no *listed* child looks exactly like one nobody has built on yet.
  /// Metadata is a few hundred bytes; it's the content that gets large.
  Future<void> prune() async {
    final policy = await backupPolicyStore.load();

    // Only commits whose content is still here are real candidates. Feeding
    // the pruner the full (ever-growing) metadata history instead would let
    // an "evenly spaced" recomputation later decide to keep a commit whose
    // object an earlier pass already discarded — nothing to keep, but it'd
    // still count as kept, so today would silently end up under the limit.
    final allCommits = await commitStore.loadAll();
    final available = <Commit>[];
    for (final commit in allCommits) {
      if (await objectStore.exists(commit.commitId)) {
        available.add(commit);
      }
    }

    final toDelete = CommitPruner.commitsToDelete(
      available,
      policy,
      now: DateTime.now(),
    );

    for (final commitId in toDelete) {
      await objectStore.delete(commitId);
    }
  }

  Future<Commit> commitFile(
    File file, {
    required List<UUID7> parentCommitIds,
    required String author,
    required String device,
  }) async {
    return commitBytes(
      await file.readAsBytes(),
      parentCommitIds: parentCommitIds,
      author: author,
      device: device,
    );
  }

  /// Restoring never rewinds history: it appends a new commit whose content
  /// is a copy of [commitId], parented on the current head(s).
  Future<Commit> restore(
    UUID7 commitId, {
    required String author,
    required String device,
  }) async {
    final graph = await loadGraph();
    final bytes = await objectStore.read(commitId);

    return commitBytes(
      bytes,
      parentCommitIds: graph.heads.map((head) => head.commitId).toList(),
      author: author,
      device: device,
    );
  }

  /// Resolves a conflict by creating a merge commit with both heads as
  /// parents, whose content is the one the user picked ([winningCommitId]).
  Future<Commit> resolveConflict(
    UUID7 winningCommitId, {
    required String author,
    required String device,
  }) async {
    final graph = await loadGraph();
    if (!graph.hasConflict) {
      throw StateError('There is no conflict to resolve.');
    }

    final bytes = await objectStore.read(winningCommitId);

    return commitBytes(
      bytes,
      parentCommitIds: graph.heads.map((head) => head.commitId).toList(),
      author: author,
      device: device,
    );
  }
}
