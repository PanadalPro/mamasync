import 'commit.dart';
import 'uuid7.dart';

/// The DAG formed by a document's commits, with no I/O of its own — it is
/// built from a plain [List<Commit>] loaded by a [CommitStore].
///
/// There is no stored "current commit". The head(s) are computed here: any
/// commit that is nobody's parent is a head. One head means a single
/// current version; more than one means a conflict.
class CommitGraph {
  final List<Commit> commits;

  late final Map<UUID7, Commit> _byId = {
    for (final commit in commits) commit.commitId: commit,
  };

  CommitGraph(this.commits);

  Commit? operator [](UUID7 commitId) => _byId[commitId];

  List<Commit> get heads {
    final parentIds = commits.expand((c) => c.parentCommitIds).toSet();
    final heads = commits
        .where((c) => !parentIds.contains(c.commitId))
        .toList();
    heads.sort((a, b) => a.commitId.compareTo(b.commitId));
    return heads;
  }

  bool get hasConflict => heads.length > 1;

  /// Walks parent links to collect every ancestor of [commitId] (not
  /// including the commit itself).
  List<Commit> ancestorsOf(UUID7 commitId) {
    final visited = <UUID7>{};
    final result = <Commit>[];
    final pending = [...?_byId[commitId]?.parentCommitIds];

    while (pending.isNotEmpty) {
      final id = pending.removeLast();
      if (!visited.add(id)) continue;

      final commit = _byId[id];
      if (commit == null) continue;

      result.add(commit);
      pending.addAll(commit.parentCommitIds);
    }

    return result;
  }
}
