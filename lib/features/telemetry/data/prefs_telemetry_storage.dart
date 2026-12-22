import 'dart:async';

import 'package:runlumi_telemetry/runlumi_telemetry.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gives the telemetry client the synchronous storage it expects.
///
/// Reads come from the already loaded [SharedPreferences] cache. Writes update
/// that cache at once and finish on disk in the background.
class PrefsTelemetryStorage implements TelemetryStorage {
  const new(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  void write(String key, String value) {
    unawaited(_prefs.setString(key, value));
  }

  @override
  void remove(String key) {
    unawaited(_prefs.remove(key));
  }
}
