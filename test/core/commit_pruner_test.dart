import 'package:flutter_test/flutter_test.dart';
import 'package:mamasync/core/backup_policy.dart';
import 'package:mamasync/core/commit.dart';
import 'package:mamasync/core/commit_pruner.dart';
import 'package:mamasync/core/uuid7.dart';

/// A valid v7-format id whose ordering matches [n] (independent of
/// [createdAt]), so tests can control "chronological order within a day"
/// and "calendar day" separately.
UUID7 _id(int n) {
  return UUID7(
    '00000000-0000-7000-8000-${n.toRadixString(16).padLeft(12, '0')}',
  );
}

Commit _commit(
  int n,
  DateTime createdAt, {
  List<UUID7> parentCommitIds = const [],
}) {
  return Commit(
    commitId: _id(n),
    parentCommitIds: parentCommitIds,
    createdAt: createdAt,
    author: 'pau',
    device: 'MacBook',
    hash: 'hash$n',
    size: 1,
  );
}

void main() {
  final today = DateTime(2026, 7, 19, 12);
  final yesterday = DateTime(2026, 7, 18, 9);
  final twoDaysAgo = DateTime(2026, 7, 17, 15);

  test('keeps everything when today is under the limit', () {
    final commits = [
      _commit(0, today.add(const Duration(hours: 1))),
      _commit(
        1,
        today.add(const Duration(hours: 2)),
        parentCommitIds: [_id(0)],
      ),
      _commit(
        2,
        today.add(const Duration(hours: 3)),
        parentCommitIds: [_id(1)],
      ),
    ];

    final deleted = CommitPruner.commitsToDelete(
      commits,
      BackupPolicy.defaults(),
      now: today,
    );

    expect(deleted, isEmpty);
  });

  test(
    'spreads today evenly across the day when over the limit, keeping the ends',
    () {
      final commits = [
        for (var i = 0; i < 25; i++)
          _commit(
            i,
            today.add(Duration(minutes: i)),
            parentCommitIds: i == 0 ? const [] : [_id(i - 1)],
          ),
      ];

      final deleted = CommitPruner.commitsToDelete(
        commits,
        const BackupPolicy(
          enabled: true,
          maxVersionsToday: 10,
          dailyRetentionDays: 7,
          weeklyRetentionDays: 30,
        ),
        now: today,
      );

      expect(commits.length - deleted.length, 10);
      expect(
        deleted.contains(_id(0)),
        isFalse,
        reason: 'oldest of today must survive',
      );
      expect(deleted.contains(_id(24)), isFalse, reason: 'head must survive');
    },
  );

  test('keeps only the earliest commit of each past day', () {
    final commits = [
      _commit(0, twoDaysAgo),
      _commit(
        1,
        twoDaysAgo.add(const Duration(hours: 1)),
        parentCommitIds: [_id(0)],
      ),
      _commit(2, yesterday, parentCommitIds: [_id(1)]),
      _commit(
        3,
        yesterday.add(const Duration(hours: 2)),
        parentCommitIds: [_id(2)],
      ),
      _commit(4, today, parentCommitIds: [_id(3)]),
    ];

    final deleted = CommitPruner.commitsToDelete(
      commits,
      BackupPolicy.defaults(),
      now: today,
    );

    expect(deleted, {_id(1), _id(3)});
  });

  test('never prunes the head, even if it is not the earliest of its day', () {
    // Both commits are from a past day; #1 is the head (nobody's parent),
    // but the day-bucket rule alone would only keep #0 (the earliest).
    final commits = [
      _commit(0, yesterday),
      _commit(
        1,
        yesterday.add(const Duration(hours: 3)),
        parentCommitIds: [_id(0)],
      ),
    ];

    final deleted = CommitPruner.commitsToDelete(
      commits,
      BackupPolicy.defaults(),
      now: today,
    );

    expect(deleted, isEmpty);
  });

  test('does nothing when disabled', () {
    final commits = [
      for (var i = 0; i < 30; i++) _commit(i, today.add(Duration(minutes: i))),
    ];

    final deleted = CommitPruner.commitsToDelete(
      commits,
      const BackupPolicy(
        enabled: false,
        maxVersionsToday: 10,
        dailyRetentionDays: 7,
        weeklyRetentionDays: 30,
      ),
      now: today,
    );

    expect(deleted, isEmpty);
  });
}
