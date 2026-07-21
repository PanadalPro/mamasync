import 'backup_policy.dart';
import 'commit.dart';
import 'commit_graph.dart';
import 'uuid7.dart';

/// Decides which commits a [BackupPolicy] would discard the *content* of,
/// without touching disk itself. Callers are expected to only delete the
/// object for a returned id, never its commit metadata (deleting metadata
/// would disconnect the history graph — see where this is called from).
///
/// Retention tapers off with age:
/// - today: at most [BackupPolicy.maxVersionsToday], spread evenly across
///   the day rather than just the most recent ones.
/// - the next [BackupPolicy.dailyRetentionDays] days: one version per day
///   (the earliest).
/// - up to [BackupPolicy.weeklyRetentionDays] days out: one version per
///   calendar week (the earliest).
/// - beyond that: nothing is kept.
///
/// Whatever is currently a head is always kept, regardless of age.
class CommitPruner {
  CommitPruner._();

  static Set<UUID7> commitsToDelete(
    List<Commit> commits,
    BackupPolicy policy, {
    required DateTime now,
  }) {
    if (!policy.enabled || commits.isEmpty) {
      return {};
    }

    final heads = CommitGraph(
      commits,
    ).heads.map((commit) => commit.commitId).toSet();
    final today = _dateKey(now.toLocal());

    final todayCommits = <Commit>[];
    final byDay = <DateTime, List<Commit>>{};
    final byWeek = <DateTime, List<Commit>>{};
    final beyondRetention = <Commit>[];

    for (final commit in commits) {
      final day = _dateKey(commit.createdAt.toLocal());
      final daysAgo = today.difference(day).inDays;

      if (daysAgo <= 0) {
        todayCommits.add(commit);
      } else if (daysAgo <= policy.dailyRetentionDays) {
        byDay.putIfAbsent(day, () => []).add(commit);
      } else if (daysAgo <= policy.weeklyRetentionDays) {
        byWeek.putIfAbsent(_weekKey(day), () => []).add(commit);
      } else {
        beyondRetention.add(commit);
      }
    }

    final toDelete = <UUID7>{};

    todayCommits.sort((a, b) => a.commitId.compareTo(b.commitId));
    final keptToday = _spaceEvenly(todayCommits, policy.maxVersionsToday);
    for (final commit in todayCommits) {
      if (!keptToday.contains(commit.commitId)) {
        toDelete.add(commit.commitId);
      }
    }

    for (final bucket in byDay.values) {
      _markAllButEarliest(bucket, toDelete);
    }
    for (final bucket in byWeek.values) {
      _markAllButEarliest(bucket, toDelete);
    }

    toDelete.addAll(beyondRetention.map((commit) => commit.commitId));

    toDelete.removeAll(heads);
    return toDelete;
  }

  static void _markAllButEarliest(List<Commit> bucket, Set<UUID7> toDelete) {
    bucket.sort((a, b) => a.commitId.compareTo(b.commitId));
    for (final commit in bucket.skip(1)) {
      toDelete.add(commit.commitId);
    }
  }

  static Set<UUID7> _spaceEvenly(List<Commit> sortedCommits, int maxCount) {
    final count = sortedCommits.length;
    if (count <= maxCount) {
      return sortedCommits.map((commit) => commit.commitId).toSet();
    }
    if (maxCount <= 1) {
      return {sortedCommits.last.commitId};
    }

    final kept = <UUID7>{};
    for (var i = 0; i < maxCount; i++) {
      final index = (i * (count - 1) / (maxCount - 1)).round();
      kept.add(sortedCommits[index].commitId);
    }
    return kept;
  }

  static DateTime _dateKey(DateTime dateTime) {
    return DateTime(dateTime.year, dateTime.month, dateTime.day);
  }

  static DateTime _weekKey(DateTime day) =>
      day.subtract(Duration(days: day.weekday - 1));
}
