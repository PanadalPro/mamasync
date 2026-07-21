// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get spanish => 'Spanish';

  @override
  String get deviceName => 'Device name';

  @override
  String get deviceNameHint => 'e.g. MacBook Pro';

  @override
  String get protectFile => 'Protect file...';

  @override
  String get stopProtectingFile => 'Stop protecting file...';

  @override
  String get openVersionReadOnly => 'Open version (read-only)...';

  @override
  String get recoverVersion => 'Recover version...';

  @override
  String get configureBackups => 'Configure backups...';

  @override
  String get openDocuments => 'Open documents';

  @override
  String get noProtectedDocumentOpen => 'No protected document is open';

  @override
  String get stopWatchingTooltip => 'Stop watching this document';

  @override
  String stopWatchingTitle(String documentName) {
    return 'Stop watching \"$documentName\"?';
  }

  @override
  String get stopWatchingMessage =>
      'MamaSync will stop tracking changes to this document. If it is still open somewhere and gets saved again after this, that change won\'t be protected.';

  @override
  String get close => 'Close';

  @override
  String get selectFileToProtect => 'Select a file to protect';

  @override
  String get protectThisFileTitle => 'Protect this file?';

  @override
  String protectThisFileMessage(String fileName) {
    return 'This turns \"$fileName\" into a MamaSync protected document and removes the original file. You keep editing it normally afterwards.';
  }

  @override
  String get protect => 'Protect';

  @override
  String protectedAs(String path) {
    return 'Protected as $path';
  }

  @override
  String get selectProtectedDocumentToStop =>
      'Select a protected document to stop protecting';

  @override
  String get stopProtectingTitle => 'Stop protecting this file?';

  @override
  String stopProtectingMessage(String fileName) {
    return 'This keeps only the most recent version of \"$fileName\" and permanently deletes the rest of its history.';
  }

  @override
  String get stopProtecting => 'Stop protecting';

  @override
  String restoredAs(String path) {
    return 'Restored as $path';
  }

  @override
  String get selectProtectedDocument => 'Select a protected document';

  @override
  String openedReadOnly(String path) {
    return 'Opened read-only: $path';
  }

  @override
  String get recoverThisVersionTitle => 'Recover this version?';

  @override
  String recoverThisVersionMessage(String date) {
    return 'This creates a new version from $date and makes it the current one. Nothing is deleted.';
  }

  @override
  String get recover => 'Recover';

  @override
  String recoveredAsNewVersion(String commitId) {
    return 'Recovered as the new version ($commitId).';
  }

  @override
  String backupSettingsSaved(String fileName) {
    return 'Backup settings saved for \"$fileName\"';
  }

  @override
  String get invalidProtectedDocument =>
      'Please select a .mms protected document.';

  @override
  String errorMessage(String error) {
    return 'Error: $error';
  }

  @override
  String get confirm => 'Confirm';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get selectVersion => 'Select a version';

  @override
  String get noVersionsFound => 'No versions found.';

  @override
  String get rootVersionTag => 'root';

  @override
  String get mergeVersionTag => 'merge';

  @override
  String get automaticallyPruneOldVersions =>
      'Automatically prune old versions';

  @override
  String get maxVersionsToday => 'Max versions kept from today';

  @override
  String get dailyRetentionDays => 'Days to keep one version per day';

  @override
  String get weeklyRetentionDays => 'Days to keep one version per week';

  @override
  String get backupRetentionExplanation =>
      'Beyond that, older versions are deleted. The current version is never removed.';
}
