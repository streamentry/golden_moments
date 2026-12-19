import 'package:shared_preferences/shared_preferences.dart';

/// The person's own yes or no to anonymous usage statistics, kept on this
/// phone.
///
/// Policy (maintainer decision 2026-12-19): in a build that is set up for
/// telemetry the answer is yes until the person says no, and a no is kept for
/// good. Only a missing answer means yes. An answer that cannot be read counts
/// as no, so a damaged setting never turns statistics on.
class TelemetryConsentStore {
  const new();

  static const String key = 'gm.telemetry.consent.v1';

  /// What a phone that has never been asked, or never answered, gets.
  static const bool defaultConsent = true;

  Future<bool> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!prefs.containsKey(key)) return defaultConsent;
      return prefs.getBool(key) ?? false;
    } on Object {
      return false;
    }
  }

  /// Returns false when the answer could not be saved.
  Future<bool> save({required bool consent}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setBool(key, consent);
    } on Object {
      return false;
    }
  }
}
