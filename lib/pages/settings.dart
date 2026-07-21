import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:mamasync/core/document_session.dart';
import 'package:mamasync/core/identity.dart';
import 'package:mamasync/core/open_document.dart';
import 'package:mamasync/core/protection_service.dart';
import 'package:mamasync/l10n/l10n.dart';
import 'package:path/path.dart' as p;

import 'dialogs.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    required this.sessions,
    required this.protectionService,
    required this.onCloseSession,
    required this.onLocaleChanged,
    super.key,
  });

  final List<DocumentSession> sessions;
  final ProtectionService protectionService;
  final Future<void> Function(DocumentSession session) onCloseSession;
  final Future<void> Function(Locale locale) onLocaleChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currentLocale = Locale(Localizations.localeOf(context).languageCode);

    return Scaffold(
      appBar: AppBar(title: const Text('MamaSync')),
      body: Column(
        children: [
          ListTile(
            title: Text(l10n.language),
            trailing: DropdownButton<Locale>(
              value: currentLocale,
              onChanged: (locale) async {
                if (locale != null) {
                  await widget.onLocaleChanged(locale);
                }
              },
              items: [
                DropdownMenuItem(
                  value: const Locale('en'),
                  child: Text(l10n.english),
                ),
                DropdownMenuItem(
                  value: const Locale('es'),
                  child: Text(l10n.spanish),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: Text(l10n.deviceName),
            subtitle: Text(Identity.device),
            trailing: const Icon(Icons.edit),
            onTap: _editDeviceName,
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () => _protectFile(context),
                  child: Text(l10n.protectFile),
                ),
                ElevatedButton(
                  onPressed: () => _stopProtecting(context),
                  child: Text(l10n.stopProtectingFile),
                ),
                ElevatedButton(
                  onPressed: () => _openVersion(context),
                  child: Text(l10n.openVersionReadOnly),
                ),
                ElevatedButton(
                  onPressed: () => _recoverVersion(context),
                  child: Text(l10n.recoverVersion),
                ),
                ElevatedButton(
                  onPressed: () => _configureBackups(context),
                  child: Text(l10n.configureBackups),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.openDocuments,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ),
          Expanded(
            child: widget.sessions.isEmpty
                ? Center(child: Text(l10n.noProtectedDocumentOpen))
                : ListView.builder(
                    itemCount: widget.sessions.length,
                    itemBuilder: (context, index) {
                      final session = widget.sessions[index];
                      return ListTile(
                        leading: const Icon(Icons.folder_copy_outlined),
                        title: Text(session.displayName),
                        subtitle: Text(session.document.packagePath.path),
                        trailing: IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: l10n.stopWatchingTooltip,
                          onPressed: () => _closeSession(context, session),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _editDeviceName() async {
    final l10n = context.l10n;
    final name = await Dialogs.promptText(
      context,
      title: l10n.deviceName,
      initialValue: Identity.device,
      hintText: l10n.deviceNameHint,
    );
    if (name == null) {
      return;
    }

    await Identity.setDeviceOverride(name);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _closeSession(
    BuildContext context,
    DocumentSession session,
  ) async {
    final l10n = context.l10n;
    final confirmed = await Dialogs.confirm(
      context,
      title: l10n.stopWatchingTitle(session.displayName),
      message: l10n.stopWatchingMessage,
      confirmLabel: l10n.close,
      destructive: true,
    );
    if (!confirmed) {
      return;
    }

    await widget.onCloseSession(session);
  }

  Future<void> _protectFile(BuildContext context) async {
    final l10n = context.l10n;
    final result = await FilePicker.pickFiles(
      dialogTitle: l10n.selectFileToProtect,
    );
    final path = result?.files.single.path;
    if (path == null || !context.mounted) {
      return;
    }

    final confirmed = await Dialogs.confirm(
      context,
      title: l10n.protectThisFileTitle,
      message: l10n.protectThisFileMessage(p.basename(path)),
      confirmLabel: l10n.protect,
    );
    if (!confirmed) {
      return;
    }

    try {
      final packagePath = await widget.protectionService.protect(File(path));
      if (!context.mounted) return;
      _showSuccess(context, l10n.protectedAs(packagePath.path));
    } catch (error) {
      if (!context.mounted) return;
      _showError(context, error);
    }
  }

  Future<void> _stopProtecting(BuildContext context) async {
    final l10n = context.l10n;
    final path = await _pickMmsPackage(
      context,
      dialogTitle: l10n.selectProtectedDocumentToStop,
    );
    if (path == null || !context.mounted) {
      return;
    }

    final confirmed = await Dialogs.confirm(
      context,
      title: l10n.stopProtectingTitle,
      message: l10n.stopProtectingMessage(p.basename(path)),
      confirmLabel: l10n.stopProtecting,
      destructive: true,
    );
    if (!confirmed) {
      return;
    }

    try {
      final file = await widget.protectionService.unprotect(Directory(path));
      if (!context.mounted) return;
      _showSuccess(context, l10n.restoredAs(file.path));
    } catch (error) {
      if (!context.mounted) return;
      _showError(context, error);
    }
  }

  Future<void> _openVersion(BuildContext context) async {
    final l10n = context.l10n;
    final path = await _pickMmsPackage(
      context,
      dialogTitle: l10n.selectProtectedDocument,
    );
    if (path == null) {
      return;
    }

    try {
      final document = await OpenDocument.open(Directory(path));
      final versions = await widget.protectionService.listVersions(document);
      if (!context.mounted) return;

      final commit = await Dialogs.pickCommit(context, versions);
      if (commit == null) return;

      final file = await widget.protectionService.openVersionReadOnly(
        document,
        commit.commitId,
      );
      if (!context.mounted) return;
      _showSuccess(context, l10n.openedReadOnly(file.path));
    } catch (error) {
      if (!context.mounted) return;
      _showError(context, error);
    }
  }

  Future<void> _recoverVersion(BuildContext context) async {
    final l10n = context.l10n;
    final path = await _pickMmsPackage(
      context,
      dialogTitle: l10n.selectProtectedDocument,
    );
    if (path == null) {
      return;
    }

    try {
      final document = await OpenDocument.open(Directory(path));
      final versions = await widget.protectionService.listVersions(document);
      if (!context.mounted) return;

      final commit = await Dialogs.pickCommit(context, versions);
      if (commit == null || !context.mounted) return;

      final confirmed = await Dialogs.confirm(
        context,
        title: l10n.recoverThisVersionTitle,
        message: l10n.recoverThisVersionMessage(
          Dialogs.formatDate(context, commit.createdAt.toLocal()),
        ),
        confirmLabel: l10n.recover,
      );
      if (!confirmed) return;

      final newCommit = await widget.protectionService.recoverVersion(
        document,
        commit.commitId,
      );
      if (!context.mounted) return;
      _showSuccess(
        context,
        l10n.recoveredAsNewVersion(newCommit.commitId.toString()),
      );
    } catch (error) {
      if (!context.mounted) return;
      _showError(context, error);
    }
  }

  Future<void> _configureBackups(BuildContext context) async {
    final l10n = context.l10n;
    final path = await _pickMmsPackage(
      context,
      dialogTitle: l10n.selectProtectedDocument,
    );
    if (path == null) {
      return;
    }

    try {
      final document = await OpenDocument.open(Directory(path));
      final currentPolicy = await widget.protectionService.getBackupPolicy(
        document,
      );
      if (!context.mounted) return;

      final newPolicy = await Dialogs.promptBackupPolicy(
        context,
        initialValue: currentPolicy,
      );
      if (newPolicy == null) return;

      await widget.protectionService.setBackupPolicy(document, newPolicy);
      if (!context.mounted) return;
      _showSuccess(context, l10n.backupSettingsSaved(p.basename(path)));
    } catch (error) {
      if (!context.mounted) return;
      _showError(context, error);
    }
  }

  Future<String?> _pickMmsPackage(
    BuildContext context, {
    required String dialogTitle,
  }) async {
    // `.mms` is a macOS package: a folder picker (canChooseFiles = false)
    // makes NSOpenPanel treat it as a navigable directory instead of a
    // selectable item. A file picker filtered to the extension treats it
    // the same way Finder does for any other package (.app, ...).
    final String? path;
    if (Platform.isWindows) {
      path = await FilePicker.getDirectoryPath(dialogTitle: dialogTitle);
    } else {
      final result = await FilePicker.pickFiles(
        dialogTitle: dialogTitle,
        type: FileType.custom,
        allowedExtensions: ['mms'],
      );
      path = result?.files.single.path;
    }
    if (path == null) {
      return null;
    }

    final isValid =
        p.extension(path).toLowerCase() == '.mms' &&
        await File(p.join(path, 'document.json')).exists();
    if (!isValid) {
      if (context.mounted) {
        _showError(context, context.l10n.invalidProtectedDocument);
      }
      return null;
    }

    return path;
  }

  void _showSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.errorMessage('$error'))),
    );
  }
}
