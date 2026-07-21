/// How many versions of a document `.mms` keeps, configured per document.
///
/// Older versions are still deleted (breaking the "history is never
/// auto-removed" default) on purpose, to keep storage bounded; this is an
/// explicit opt-in per document, not a global behavior change.
///
/// Retention tapers off with age: today keeps up to [maxVersionsToday]
/// versions spread across the day; each of the next [dailyRetentionDays]
/// days keeps its earliest version; each week after that, up to
/// [weeklyRetentionDays] days out, keeps its earliest version; anything
/// older than [weeklyRetentionDays] is deleted entirely.
class BackupPolicy {
  final bool enabled;
  final int maxVersionsToday;
  final int dailyRetentionDays;
  final int weeklyRetentionDays;

  const BackupPolicy({
    required this.enabled,
    required this.maxVersionsToday,
    required this.dailyRetentionDays,
    required this.weeklyRetentionDays,
  });

  factory BackupPolicy.defaults() => const BackupPolicy(
    enabled: true,
    maxVersionsToday: 10,
    dailyRetentionDays: 7,
    weeklyRetentionDays: 30,
  );

  factory BackupPolicy.fromJson(Map<String, dynamic> json) {
    return BackupPolicy(
      enabled: json['enabled'] as bool,
      maxVersionsToday: json['maxVersionsToday'] as int,
      dailyRetentionDays: json['dailyRetentionDays'] as int,
      weeklyRetentionDays: json['weeklyRetentionDays'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'maxVersionsToday': maxVersionsToday,
    'dailyRetentionDays': dailyRetentionDays,
    'weeklyRetentionDays': weeklyRetentionDays,
  };
}
