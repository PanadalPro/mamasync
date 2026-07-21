import 'package:flutter/material.dart';
import 'package:mamasync/core/backup_policy.dart';
import 'package:mamasync/core/commit.dart';
import 'package:mamasync/l10n/l10n.dart';

/// Modal dialogs shared by the settings page actions.
class Dialogs {
  Dialogs._();

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String? confirmLabel,
    bool destructive = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: destructive
                ? TextButton.styleFrom(foregroundColor: Colors.red)
                : null,
            child: Text(confirmLabel ?? context.l10n.confirm),
          ),
        ],
      ),
    );

    return confirmed ?? false;
  }

  static Future<Commit?> pickCommit(
    BuildContext context,
    List<Commit> commits,
  ) {
    return showDialog<Commit>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.selectVersion),
        content: SizedBox(
          width: 420,
          height: 420,
          child: commits.isEmpty
              ? Center(child: Text(context.l10n.noVersionsFound))
              : ListView.builder(
                  itemCount: commits.length,
                  itemBuilder: (context, index) {
                    final commit = commits[index];
                    final tags = [
                      if (commit.isRoot) context.l10n.rootVersionTag,
                      if (commit.isMerge) context.l10n.mergeVersionTag,
                    ];
                    final subtitle = [
                      commit.author,
                      commit.device,
                      if (tags.isNotEmpty) tags.join(', '),
                    ].join(' · ');

                    return ListTile(
                      title: Text(
                        formatDate(context, commit.createdAt.toLocal()),
                      ),
                      subtitle: Text(subtitle),
                      onTap: () => Navigator.pop(context, commit),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
        ],
      ),
    );
  }

  static Future<String?> promptText(
    BuildContext context, {
    required String title,
    String? initialValue,
    String? hintText,
  }) {
    final controller = TextEditingController(text: initialValue);

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: hintText),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(context.l10n.save),
          ),
        ],
      ),
    );
  }

  static Future<BackupPolicy?> promptBackupPolicy(
    BuildContext context, {
    required BackupPolicy initialValue,
  }) {
    return showDialog<BackupPolicy>(
      context: context,
      builder: (context) => _BackupPolicyDialog(initialValue: initialValue),
    );
  }

  static String formatDate(BuildContext context, DateTime date) {
    final material = MaterialLocalizations.of(context);
    final formattedDate = material.formatMediumDate(date);
    final formattedTime = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
    );
    return '$formattedDate $formattedTime';
  }
}

class _BackupPolicyDialog extends StatefulWidget {
  const _BackupPolicyDialog({required this.initialValue});

  final BackupPolicy initialValue;

  @override
  State<_BackupPolicyDialog> createState() => _BackupPolicyDialogState();
}

class _BackupPolicyDialogState extends State<_BackupPolicyDialog> {
  late bool _enabled = widget.initialValue.enabled;
  late final _maxController = TextEditingController(
    text: widget.initialValue.maxVersionsToday.toString(),
  );
  late final _dailyController = TextEditingController(
    text: widget.initialValue.dailyRetentionDays.toString(),
  );
  late final _weeklyController = TextEditingController(
    text: widget.initialValue.weeklyRetentionDays.toString(),
  );

  @override
  void dispose() {
    _maxController.dispose();
    _dailyController.dispose();
    _weeklyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AlertDialog(
      title: Text(l10n.configureBackups),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.automaticallyPruneOldVersions),
            value: _enabled,
            onChanged: (value) => setState(() => _enabled = value),
          ),
          TextField(
            controller: _maxController,
            enabled: _enabled,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.maxVersionsToday),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _dailyController,
            enabled: _enabled,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.dailyRetentionDays),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _weeklyController,
            enabled: _enabled,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.weeklyRetentionDays),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.backupRetentionExplanation,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () {
            final maxVersionsToday = _positiveIntOr(
              _maxController.text,
              widget.initialValue.maxVersionsToday,
            );
            final dailyRetentionDays = _positiveIntOr(
              _dailyController.text,
              widget.initialValue.dailyRetentionDays,
            );
            final weeklyRetentionDays = _positiveIntOr(
              _weeklyController.text,
              widget.initialValue.weeklyRetentionDays,
            );

            Navigator.pop(
              context,
              BackupPolicy(
                enabled: _enabled,
                maxVersionsToday: maxVersionsToday,
                dailyRetentionDays: dailyRetentionDays,
                // The weekly tier only makes sense past the daily one.
                weeklyRetentionDays: weeklyRetentionDays < dailyRetentionDays
                    ? dailyRetentionDays
                    : weeklyRetentionDays,
              ),
            );
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }

  int _positiveIntOr(String text, int fallback) {
    final parsed = int.tryParse(text);
    return (parsed == null || parsed < 1) ? fallback : parsed;
  }
}
