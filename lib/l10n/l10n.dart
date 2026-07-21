import 'package:flutter/widgets.dart';
import 'package:mamasync/l10n/app_localizations.dart';

export 'app_localizations.dart';

extension AppLocalizationsExtension on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
