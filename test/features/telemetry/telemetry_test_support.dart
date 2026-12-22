import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:golden_moments/features/telemetry/app_telemetry.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_config.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_consent_store.dart';
import 'package:runlumi_telemetry/runlumi_telemetry.dart';

/// The public test key from the shared protocol vector. Not a real key.
const String testKey = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8';

const TelemetryConfig testConfig = TelemetryConfig(
  endpoint: 'https://telemetry.example.test',
  key: testKey,
  kid: 'v1',
);

/// Decrypts and records every batch, so tests read what would leave the phone.
class RecordingTransport implements TelemetryTransport {
  final List<Uri> urls = <Uri>[];
  final List<Map<String, dynamic>> batches = <Map<String, dynamic>>[];

  List<Map<String, dynamic>> get events => <Map<String, dynamic>>[
    for (final batch in batches)
      ...(batch['events'] as List<dynamic>).cast<Map<String, dynamic>>(),
  ];

  List<String> get names => events.map((e) => e['name'] as String).toList();

  @override
  Future<TelemetryResponse> post(
    Uri url,
    String body, {
    required Future<void> abort,
  }) async {
    final outer = jsonDecode(body) as Map<String, dynamic>;
    final clear = TelemetryWire.open(
      sealed: TelemetryWire.base64UrlDecode(outer['ciphertext'] as String),
      key: testKey,
      kid: outer['kid'] as String,
      nonce: TelemetryWire.base64UrlDecode(outer['nonce'] as String),
    );
    urls.add(url);
    batches.add(jsonDecode(utf8.decode(clear)) as Map<String, dynamic>);
    return const TelemetryResponse(202, body: '{}');
  }
}

/// A timer that never fires, so flushes happen only when the app asks.
class IdleTimer implements Timer {
  @override
  bool get isActive => false;

  @override
  int get tick => 0;

  @override
  void cancel() {}
}

class FixedConsentStore implements TelemetryConsentStore {
  new({this.saves = true, this.initial = TelemetryConsentStore.defaultConsent});

  final bool saves;
  final bool initial;
  final List<bool> saved = <bool>[];

  @override
  Future<bool> load() async => initial;

  @override
  Future<bool> save({required bool consent}) async {
    saved.add(consent);
    return saves;
  }
}

class Built {
  new(this.telemetry, this.transport, this.clock);

  final AppTelemetry telemetry;
  final RecordingTransport transport;
  final TestClock clock;
}

class TestClock {
  new(this.now);
  DateTime now;
}

Future<Built> buildTelemetry({
  TelemetryConfig config = testConfig,
  TelemetryConsentStore store = const TelemetryConsentStore(),
  TargetPlatform platform = TargetPlatform.android,
  bool isWeb = false,
  DateTime? now,
}) async {
  final transport = RecordingTransport();
  final clock = TestClock(now ?? DateTime.utc(2026, 12, 14, 12));
  final telemetry = await AppTelemetry.create(
    config: config,
    store: store,
    platform: platform,
    isWeb: isWeb,
    isDebug: false,
    appVersion: '1.11.0+15',
    languageCode: 'en',
    transport: transport,
    clock: () => clock.now,
    random: Random(7),
    timerFactory: (_, _) => IdleTimer(),
  );
  return Built(telemetry, transport, clock);
}

Future<void> settle() => Future<void>.delayed(Duration.zero);
