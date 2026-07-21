import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Who/what is creating a commit.
class Identity {
  Identity._();

  static const _deviceOverrideKey = 'device_name_override';

  static String? _deviceOverride;

  /// Loads the persisted device name override, if any. Call once at
  /// startup, before any commit can be created.
  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _deviceOverride = _normalize(prefs.getString(_deviceOverrideKey));
  }

  /// The OS user creating a commit.
  static String get author =>
      Platform.environment['USER'] ??
      Platform.environment['USERNAME'] ??
      'unknown';

  /// The machine creating a commit: the hostname, unless overridden from
  /// settings.
  static String get device => _deviceOverride ?? Platform.localHostname;

  static Future<void> setDeviceOverride(String? name) async {
    _deviceOverride = _normalize(name);

    final prefs = await SharedPreferences.getInstance();
    if (_deviceOverride == null) {
      await prefs.remove(_deviceOverrideKey);
    } else {
      await prefs.setString(_deviceOverrideKey, _deviceOverride!);
    }
  }

  static String? _normalize(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
