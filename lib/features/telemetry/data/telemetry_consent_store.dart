import 'package:shared_preferences/shared_preferences.dart';

/// The person's own yes or no to anonymous usage counts, kept on this phone.
///
/// The answer is no until they choose yes. Anything unreadable, missing or not
/// a plain true counts as no.
class TelemetryConsentStore {
  const new();

  static const String key = 'gm.telemetry.consent.v1';

  Future<bool> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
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
