import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/telemetry/app_telemetry.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_config.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_consent_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'telemetry_test_support.dart';

/// Everything the app is allowed to say. Events come only from the client's
/// own lifecycle, and no property can carry content.
const _lifecycleEvents = {
  'first_open',
  'session_start',
  'session_end',
  'active_day',
  'telemetry_queue_loss',
};
const _allowedProps = {'duration_seconds', 'dropped_count'};
const _allowedMetadata = {'version', 'build', 'locale', 'sdk_version'};

Future<Set<String>> _storedKeys() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getKeys();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('a build that is not configured', () {
    test('has no telemetry and writes nothing', () async {
      final telemetry = await AppTelemetry.create();
      expect(telemetry.isAvailable, isFalse);
      expect(telemetry.isEnabled, isFalse);
      telemetry
        ..onForeground()
        ..onHeartbeat()
        ..onBackground();
      expect(await telemetry.setConsent(consent: true), isFalse);
      expect(telemetry.isEnabled, isFalse);
      expect(await _storedKeys(), isEmpty);
    });

    test('an unusable config is the same as none', () async {
      const bad = TelemetryConfig(
        endpoint: 'http://telemetry.example.test',
        key: testKey,
        kid: 'v1',
      );
      final built = await buildTelemetry(config: bad);
      expect(built.telemetry.isAvailable, isFalse);
      expect(built.telemetry.isEnabled, isFalse);
      expect(await built.telemetry.setConsent(consent: true), isFalse);
      built.telemetry.onForeground();
      await settle();
      expect(built.transport.batches, isEmpty);
      expect(await _storedKeys(), isEmpty);
    });

    test('the browser and desktop catalog never get telemetry', () async {
      for (final (platform, web) in [
        (TargetPlatform.android, true),
        (TargetPlatform.iOS, true),
        (TargetPlatform.macOS, false),
        (TargetPlatform.windows, false),
        (TargetPlatform.linux, false),
      ]) {
        final built = await buildTelemetry(platform: platform, isWeb: web);
        expect(built.telemetry.isAvailable, isFalse, reason: '$platform $web');
        expect(built.telemetry.isEnabled, isFalse, reason: '$platform $web');
        expect(await built.telemetry.setConsent(consent: true), isFalse);
        built.telemetry.onForeground();
        await settle();
        expect(built.transport.batches, isEmpty);
      }
      expect(await _storedKeys(), isEmpty);
    });
  });

  group('a configured build on a phone, before any choice', () {
    test('is on from the first launch, with no prompt', () async {
      final built = await buildTelemetry();
      expect(built.telemetry.isAvailable, isTrue);
      expect(built.telemetry.isEnabled, isTrue);
      built.telemetry.onForeground();
      await settle();
      expect(built.transport.names, ['first_open', 'session_start']);
    });

    test('asking for nothing writes no answer of its own', () async {
      final built = await buildTelemetry();
      built.telemetry.onForeground();
      await settle();
      expect(await _storedKeys(), isNot(contains(TelemetryConsentStore.key)));
    });

    test('a visit is counted with only the lifecycle facts', () async {
      final built = await buildTelemetry();
      built.telemetry.onForeground();
      await settle();
      expect(built.transport.names, ['first_open', 'session_start']);

      built.clock.now = built.clock.now.add(const Duration(seconds: 95));
      built.telemetry.onBackground();
      await settle();
      expect(built.transport.names.last, 'session_end');
      expect(built.transport.events.last['props'], {'duration_seconds': 95});
    });

    test('the batch identifies the app, platform and build only', () async {
      final built = await buildTelemetry();
      built.telemetry.onForeground();
      await settle();
      final batch = built.transport.batches.single;
      expect(
        built.transport.urls.single.toString(),
        'https://telemetry.example.test/v1/ingest',
      );
      expect(batch['app'], 'com.mindfulness.goldenmoments');
      expect(batch['environment'], 'production');
      expect(batch['platform'], 'android');
      expect(batch['version'], '1.11.0');
      expect(batch['locale'], 'en');
      expect(batch.keys.toSet(), {
        'app',
        'environment',
        'platform',
        'version',
        'locale',
        'events',
      });
    });

    test('both phone platforms report under the same app id', () async {
      final android = await buildTelemetry();
      android.telemetry.onForeground();
      await settle();
      SharedPreferences.setMockInitialValues({});
      final ios = await buildTelemetry(platform: TargetPlatform.iOS);
      ios.telemetry.onForeground();
      await settle();
      expect(
        android.transport.batches.single['app'],
        'com.mindfulness.goldenmoments',
      );
      expect(
        ios.transport.batches.single['app'],
        'com.mindfulness.goldenmoments',
      );
      expect(android.transport.batches.single['platform'], 'android');
      expect(ios.transport.batches.single['platform'], 'ios');
    });

    test('nothing but the allowlist can be in any event', () async {
      final built = await buildTelemetry();
      built.telemetry.onForeground();
      for (var i = 0; i < 3; i++) {
        built.clock.now = built.clock.now.add(const Duration(minutes: 30));
        built.telemetry
          ..onHeartbeat()
          ..onBackground();
        await settle();
        built.telemetry.onForeground();
        await settle();
      }
      expect(built.transport.events, isNotEmpty);
      for (final event in built.transport.events) {
        expect(_lifecycleEvents, contains(event['name']));
        expect(
          (event['props'] as Map<String, dynamic>).keys,
          everyElement(isIn(_allowedProps)),
        );
        expect(
          (event['metadata'] as Map<String, dynamic>).keys,
          everyElement(isIn(_allowedMetadata)),
        );
      }
    });

    test('a new UTC day during a visit adds one active_day', () async {
      final built = await buildTelemetry(
        now: DateTime.utc(2026, 12, 14, 23, 59),
      );
      built.telemetry.onForeground();
      await settle();
      built.clock.now = DateTime.utc(2026, 12, 15, 0, 1);
      built.telemetry
        ..onHeartbeat()
        ..onHeartbeat()
        ..onBackground();
      await settle();
      expect(
        built.transport.names.where((n) => n == 'active_day'),
        hasLength(1),
      );
    });

    test('the same install carries on after a restart, without a second '
        'first_open', () async {
      final first = await buildTelemetry();
      first.telemetry.onForeground();
      await settle();
      first.telemetry.onBackground();
      await settle();

      final second = await buildTelemetry();
      expect(second.telemetry.isEnabled, isTrue);
      second.telemetry.onForeground();
      await settle();
      expect(second.transport.names, ['session_start']);
      expect(
        second.transport.events.single['install_id'],
        first.transport.events.first['install_id'],
      );
    });

    test('turning it on when it is already on changes nothing', () async {
      final built = await buildTelemetry();
      built.telemetry.onForeground();
      await settle();
      expect(await built.telemetry.setConsent(consent: true), isTrue);
      await settle();
      expect(built.transport.names, ['first_open', 'session_start']);
    });
  });

  group('when the person turns it off', () {
    test(
      'unsent events are dropped and nothing more leaves the phone',
      () async {
        final built = await buildTelemetry();
        built.telemetry.onForeground();
        await settle();
        final sentBefore = built.transport.batches.length;
        built.telemetry.onHeartbeat();

        expect(await built.telemetry.setConsent(consent: false), isTrue);
        expect(built.telemetry.isEnabled, isFalse);

        built.telemetry
          ..onBackground()
          ..onForeground()
          ..onBackground();
        await settle();
        expect(built.transport.batches.length, sentBefore);
        final keys = await _storedKeys();
        expect(keys.where((k) => k.endsWith(':queue')), isEmpty);
        expect(keys.where((k) => k.endsWith(':install')), isEmpty);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool(TelemetryConsentStore.key), isFalse);
      },
    );

    test('an unsent first_open is wiped, so nothing is sent at all', () async {
      final built = await buildTelemetry();
      // Off before the app ever came to the front: the first_open that was
      // queued at launch must not go out.
      expect(await built.telemetry.setConsent(consent: false), isTrue);
      built.telemetry.onForeground();
      await settle();
      expect(built.transport.batches, isEmpty);
      final keys = await _storedKeys();
      expect(keys.where((k) => k.endsWith(':queue')), isEmpty);
      expect(keys.where((k) => k.endsWith(':install')), isEmpty);
    });

    test('stays off after a restart, however often the app opens', () async {
      final first = await buildTelemetry();
      await first.telemetry.setConsent(consent: false);
      for (var i = 0; i < 3; i++) {
        final next = await buildTelemetry();
        expect(next.telemetry.isEnabled, isFalse);
        next.telemetry
          ..onForeground()
          ..onHeartbeat()
          ..onBackground();
        await settle();
        expect(next.transport.batches, isEmpty);
      }
      final keys = await _storedKeys();
      expect(keys.where((k) => k.endsWith(':queue')), isEmpty);
      expect(keys.where((k) => k.endsWith(':install')), isEmpty);
    });

    test('is honoured even if the answer cannot be saved', () async {
      final store = FixedConsentStore(saves: false);
      final built = await buildTelemetry(store: store);
      expect(built.telemetry.isEnabled, isTrue);
      await built.telemetry.setConsent(consent: false);
      expect(built.telemetry.isEnabled, isFalse);
      built.telemetry.onForeground();
      await settle();
      expect(built.transport.batches, isEmpty);

      // Even a restart that finds no saved answer stays off, because the
      // client keeps its own mark.
      final restarted = await buildTelemetry(store: FixedConsentStore());
      expect(restarted.telemetry.isEnabled, isFalse);
      restarted.telemetry.onForeground();
      await settle();
      expect(restarted.transport.batches, isEmpty);
    });

    test('a later yes starts over with a new install id', () async {
      final built = await buildTelemetry();
      built.telemetry.onForeground();
      await settle();
      final firstInstall = built.transport.events.first['install_id'] as String;
      await built.telemetry.setConsent(consent: false);
      expect(await built.telemetry.setConsent(consent: true), isTrue);
      built.telemetry.onForeground();
      await settle();
      final lastInstall = built.transport.events.last['install_id'] as String;
      expect(lastInstall, isNot(firstInstall));
      expect(built.transport.names.last, 'session_start');
      expect(
        built.transport.names.where((n) => n == 'first_open'),
        hasLength(2),
      );
    });

    test('turning it on again needs the answer saved first', () async {
      final store = FixedConsentStore(saves: false);
      final built = await buildTelemetry(store: store);
      await built.telemetry.setConsent(consent: false);
      expect(await built.telemetry.setConsent(consent: true), isFalse);
      expect(built.telemetry.isEnabled, isFalse);
      built.telemetry.onForeground();
      await settle();
      expect(built.transport.batches, isEmpty);
    });
  });

  group('an answer that is not a plain yes or no', () {
    test('counts as no, never as the default yes', () async {
      for (final junk in <Object>['true', 1, 'yes']) {
        SharedPreferences.setMockInitialValues({
          TelemetryConsentStore.key: junk,
        });
        final built = await buildTelemetry();
        expect(built.telemetry.isEnabled, isFalse, reason: '$junk');
        built.telemetry.onForeground();
        await settle();
        expect(built.transport.batches, isEmpty, reason: '$junk');
      }
    });

    test('a saved no is read back as no', () async {
      SharedPreferences.setMockInitialValues({
        TelemetryConsentStore.key: false,
      });
      final built = await buildTelemetry();
      expect(built.telemetry.isAvailable, isTrue);
      expect(built.telemetry.isEnabled, isFalse);
    });
  });

  test('listeners hear about every change of the answer', () async {
    final built = await buildTelemetry();
    var heard = 0;
    built.telemetry.addListener(() => heard++);
    await built.telemetry.setConsent(consent: false);
    await built.telemetry.setConsent(consent: true);
    expect(heard, 2);
  });
}
