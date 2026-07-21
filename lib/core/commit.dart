import 'uuid7.dart';

/// A single immutable save. Commits form a DAG: [parentCommitIds] is empty
/// for the root commit, has one entry for a normal save, and two entries
/// for a conflict-resolution merge. Commits are never edited or deleted.
class Commit {
  final UUID7 commitId;
  final List<UUID7> parentCommitIds;
  final DateTime createdAt;
  final String author;
  final String device;
  final String hash;
  final int size;

  const Commit({
    required this.commitId,
    required this.parentCommitIds,
    required this.createdAt,
    required this.author,
    required this.device,
    required this.hash,
    required this.size,
  });

  factory Commit.create({
    required List<UUID7> parentCommitIds,
    required String author,
    required String device,
    required String hash,
    required int size,
  }) {
    return Commit(
      commitId: UUID7.generate(),
      parentCommitIds: parentCommitIds,
      createdAt: DateTime.now().toUtc(),
      author: author,
      device: device,
      hash: hash,
      size: size,
    );
  }

  bool get isRoot => parentCommitIds.isEmpty;
  bool get isMerge => parentCommitIds.length > 1;

  factory Commit.fromJson(Map<String, dynamic> json) {
    return Commit(
      commitId: UUID7(json['commitId'] as String),
      parentCommitIds: (json['parentCommitIds'] as List)
          .map((id) => UUID7(id as String))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      author: json['author'] as String,
      device: json['device'] as String,
      hash: json['hash'] as String,
      size: json['size'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
    'commitId': commitId.toString(),
    'parentCommitIds': parentCommitIds.map((id) => id.toString()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'author': author,
    'device': device,
    'hash': hash,
    'size': size,
  };
}
