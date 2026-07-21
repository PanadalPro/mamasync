import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleStore {
  LocaleStore._();

  static const _preferenceKey = 'language_code';
  static const supportedLanguageCodes = {'en', 'es'};

  static Future<Locale?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final languageCode = preferences.getString(_preferenceKey);
    if (!supportedLanguageCodes.contains(languageCode)) {
      return null;
    }

    return Locale(languageCode!);
  }

  static Future<void> save(Locale locale) async {
    if (!supportedLanguageCodes.contains(locale.languageCode)) {
      throw ArgumentError.value(locale, 'locale', 'Unsupported locale');
    }

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_preferenceKey, locale.languageCode);
  }
}
