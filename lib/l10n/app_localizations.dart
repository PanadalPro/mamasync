import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @spanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get spanish;

  /// No description provided for @deviceName.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get deviceName;

  /// No description provided for @deviceNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. MacBook Pro'**
  String get deviceNameHint;

  /// No description provided for @protectFile.
  ///
  /// In en, this message translates to:
  /// **'Protect file...'**
  String get protectFile;

  /// No description provided for @stopProtectingFile.
  ///
  /// In en, this message translates to:
  /// **'Stop protecting file...'**
  String get stopProtectingFile;

  /// No description provided for @openVersionReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Open version (read-only)...'**
  String get openVersionReadOnly;

  /// No description provided for @recoverVersion.
  ///
  /// In en, this message translates to:
  /// **'Recover version...'**
  String get recoverVersion;

  /// No description provided for @configureBackups.
  ///
  /// In en, this message translates to:
  /// **'Configure backups...'**
  String get configureBackups;

  /// No description provided for @openDocuments.
  ///
  /// In en, this message translates to:
  /// **'Open documents'**
  String get openDocuments;

  /// No description provided for @noProtectedDocumentOpen.
  ///
  /// In en, this message translates to:
  /// **'No protected document is open'**
  String get noProtectedDocumentOpen;

  /// No description provided for @stopWatchingTooltip.
  ///
  /// In en, this message translates to:
  /// **'Stop watching this document'**
  String get stopWatchingTooltip;

  /// No description provided for @stopWatchingTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop watching \"{documentName}\"?'**
  String stopWatchingTitle(String documentName);

  /// No description provided for @stopWatchingMessage.
  ///
  /// In en, this message translates to:
  /// **'MamaSync will stop tracking changes to this document. If it is still open somewhere and gets saved again after this, that change won\'t be protected.'**
  String get stopWatchingMessage;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @selectFileToProtect.
  ///
  /// In en, this message translates to:
  /// **'Select a file to protect'**
  String get selectFileToProtect;

  /// No description provided for @protectThisFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect this file?'**
  String get protectThisFileTitle;

  /// No description provided for @protectThisFileMessage.
  ///
  /// In en, this message translates to:
  /// **'This turns \"{fileName}\" into a MamaSync protected document and removes the original file. You keep editing it normally afterwards.'**
  String protectThisFileMessage(String fileName);

  /// No description provided for @protect.
  ///
  /// In en, this message translates to:
  /// **'Protect'**
  String get protect;

  /// No description provided for @protectedAs.
  ///
  /// In en, this message translates to:
  /// **'Protected as {path}'**
  String protectedAs(String path);

  /// No description provided for @selectProtectedDocumentToStop.
  ///
  /// In en, this message translates to:
  /// **'Select a protected document to stop protecting'**
  String get selectProtectedDocumentToStop;

  /// No description provided for @stopProtectingTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop protecting this file?'**
  String get stopProtectingTitle;

  /// No description provided for @stopProtectingMessage.
  ///
  /// In en, this message translates to:
  /// **'This keeps only the most recent version of \"{fileName}\" and permanently deletes the rest of its history.'**
  String stopProtectingMessage(String fileName);

  /// No description provided for @stopProtecting.
  ///
  /// In en, this message translates to:
  /// **'Stop protecting'**
  String get stopProtecting;

  /// No description provided for @restoredAs.
  ///
  /// In en, this message translates to:
  /// **'Restored as {path}'**
  String restoredAs(String path);

  /// No description provided for @selectProtectedDocument.
  ///
  /// In en, this message translates to:
  /// **'Select a protected document'**
  String get selectProtectedDocument;

  /// No description provided for @openedReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Opened read-only: {path}'**
  String openedReadOnly(String path);

  /// No description provided for @recoverThisVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'Recover this version?'**
  String get recoverThisVersionTitle;

  /// No description provided for @recoverThisVersionMessage.
  ///
  /// In en, this message translates to:
  /// **'This creates a new version from {date} and makes it the current one. Nothing is deleted.'**
  String recoverThisVersionMessage(String date);

  /// No description provided for @recover.
  ///
  /// In en, this message translates to:
  /// **'Recover'**
  String get recover;

  /// No description provided for @recoveredAsNewVersion.
  ///
  /// In en, this message translates to:
  /// **'Recovered as the new version ({commitId}).'**
  String recoveredAsNewVersion(String commitId);

  /// No description provided for @backupSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup settings saved for \"{fileName}\"'**
  String backupSettingsSaved(String fileName);

  /// No description provided for @invalidProtectedDocument.
  ///
  /// In en, this message translates to:
  /// **'Please select a .mms protected document.'**
  String get invalidProtectedDocument;

  /// No description provided for @errorMessage.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String errorMessage(String error);

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @selectVersion.
  ///
  /// In en, this message translates to:
  /// **'Select a version'**
  String get selectVersion;

  /// No description provided for @noVersionsFound.
  ///
  /// In en, this message translates to:
  /// **'No versions found.'**
  String get noVersionsFound;

  /// No description provided for @rootVersionTag.
  ///
  /// In en, this message translates to:
  /// **'root'**
  String get rootVersionTag;

  /// No description provided for @mergeVersionTag.
  ///
  /// In en, this message translates to:
  /// **'merge'**
  String get mergeVersionTag;

  /// No description provided for @automaticallyPruneOldVersions.
  ///
  /// In en, this message translates to:
  /// **'Automatically prune old versions'**
  String get automaticallyPruneOldVersions;

  /// No description provided for @maxVersionsToday.
  ///
  /// In en, this message translates to:
  /// **'Max versions kept from today'**
  String get maxVersionsToday;

  /// No description provided for @dailyRetentionDays.
  ///
  /// In en, this message translates to:
  /// **'Days to keep one version per day'**
  String get dailyRetentionDays;

  /// No description provided for @weeklyRetentionDays.
  ///
  /// In en, this message translates to:
  /// **'Days to keep one version per week'**
  String get weeklyRetentionDays;

  /// No description provided for @backupRetentionExplanation.
  ///
  /// In en, this message translates to:
  /// **'Beyond that, older versions are deleted. The current version is never removed.'**
  String get backupRetentionExplanation;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
