import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:golden_moments/features/telemetry/data/prefs_telemetry_storage.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_config.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_consent_store.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_identity.dart';
import 'package:golden_moments/shared/utils/support_info.dart' as support;
import 'package:runlumi_telemetry/runlumi_telemetry.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Anonymous usage statistics, shared by the whole app.
///
/// Policy (maintainer decision 2026-12-19): on by default in a build that is
/// set up for it, with a switch that turns it off for good. What it sends: that
/// the app was opened, how long a visit lasted in seconds, and that a new UTC
/// day began during a visit, each with a random install id, the app version,
/// the platform and the device language. It sends nothing about activities,
/// pictures, photos, notes, names, scores or anything the person typed or
/// chose, and this class offers no way to add such a thing: it has no event
/// method of its own.
///
/// It is silent unless the build was given `TELEMETRY_ENDPOINT` and
/// `TELEMETRY_KEY`, the platform is iOS or Android, and the person has not
/// turned it off. Without a usable config there is no client, no stored data
/// and no network, and the switch is hidden.
class AppTelemetry extends ChangeNotifier {
  new _(this._client, this._store);

  /// A telemetry that does nothing. Used when the build is not configured.
  factory unavailable() => AppTelemetry._(null, const TelemetryConsentStore());

  /// Builds the telemetry for this build. Never throws and never waits on the
  /// network, so it cannot hold up the first frame.
  static Future<AppTelemetry> create({
    TelemetryConfig config = TelemetryConfig.fromBuild,
    TelemetryConsentStore store = const TelemetryConsentStore(),
    TargetPlatform? platform,
    bool? isWeb,
    String? flavor,
    bool? isDebug,
    String? appVersion,
    String? languageCode,
    TelemetryTransport? transport,
    DateTime Function()? clock,
    Random? random,
    TimerFactory? timerFactory,
  }) async {
    try {
      if (!config.isUsable) return AppTelemetry.unavailable();
      final telemetryOn = telemetryPlatform(
        platform ?? defaultTargetPlatform,
        isWeb: isWeb ?? kIsWeb,
      );
      if (telemetryOn == null) return AppTelemetry.unavailable();
      final consent = await store.load();
      final prefs = await SharedPreferences.getInstance();
      final version = splitAppVersion(appVersion ?? support.appVersion);
      final client = Telemetry(
        options: TelemetryOptions(
          endpoint: config.endpoint,
          key: config.key,
          kid: config.kid,
          app: telemetryAppId,
          platform: telemetryOn,
          environment: telemetryEnvironment(
            flavor: flavor ?? appFlavor,
            isDebug: isDebug ?? kDebugMode,
          ),
          version: version.version,
          build: version.build,
          locale:
              languageCode ?? PlatformDispatcher.instance.locale.languageCode,
        ),
        storage: PrefsTelemetryStorage(prefs),
        transport: transport,
        clock: clock,
        random: random,
        timerFactory: timerFactory,
        enabled: consent,
      );
      return AppTelemetry._(client, store);
    } on Object {
      return AppTelemetry.unavailable();
    }
  }

  final Telemetry? _client;
  final TelemetryConsentStore _store;
  bool _foreground = false;
  int _change = 0;

  /// True when this build can send usage statistics at all, so a setting is
  /// worth showing. False in every build that was not given an endpoint and
  /// key, and on the web and desktop.
  bool get isAvailable => _client != null;

  /// True while statistics are on: from the first launch of a configured
  /// build until the person turns them off.
  bool get isEnabled => _client?.isEnabled ?? false;

  /// Saves and applies the person's choice. Turning it off takes effect at
  /// once: anything not yet sent is dropped and the install id is forgotten,
  /// and the client keeps its own "off" mark, so the choice stands even if the
  /// answer cannot be saved. Turning it on again needs the choice saved first,
  /// so a failed save leaves it off. Returns whether the choice now stands.
  Future<bool> setConsent({required bool consent}) async {
    final client = _client;
    if (client == null) return false;
    final mine = ++_change;
    if (!consent) {
      client.setEnabled(false);
      notifyListeners();
      await _store.save(consent: false);
      return true;
    }
    if (client.isEnabled) return true;
    final saved = await _store.save(consent: true);
    if (!saved || mine != _change) return false;
    client.setEnabled(true);
    if (_foreground) client.foreground();
    notifyListeners();
    return client.isEnabled;
  }

  /// The app came to the front.
  void onForeground() {
    _foreground = true;
    _client?.foreground();
  }

  /// The app left the front.
  void onBackground() {
    _foreground = false;
    _client?.background();
  }

  /// Called about once a minute while in front, to notice a new UTC day.
  void onHeartbeat() => _client?.heartbeat();

  @override
  void dispose() {
    _client?.dispose();
    super.dispose();
  }
}
