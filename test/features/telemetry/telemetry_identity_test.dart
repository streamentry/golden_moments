import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_identity.dart';
import 'package:runlumi_telemetry/runlumi_telemetry.dart';

void main() {
  group('application ids', () {
    test('the Android id matches applicationId in build.gradle', () {
      final gradle = File('android/app/build.gradle').readAsStringSync();
      final match = RegExp('applicationId "([^"]+)"').firstMatch(gradle);
      expect(match, isNotNull);
      expect(androidAppId, match!.group(1)!.toLowerCase());
    });

    test('the iOS id matches the Runner bundle identifier', () {
      final project = File('ios/Runner.xcodeproj/project.pbxproj')
          .readAsStringSync();
      final ids = RegExp('PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);')
          .allMatches(project)
          .map((m) => m.group(1)!)
          .toSet();
      expect(ids, contains(iosAppId));
    });

    test('both ids satisfy the service pattern', () {
      final pattern = RegExp(r'^[a-z0-9][a-z0-9._-]{0,127}$');
      expect(androidAppId, matches(pattern));
      expect(iosAppId, matches(pattern));
      expect(telemetryAppId(TelemetryPlatform.android), androidAppId);
      expect(telemetryAppId(TelemetryPlatform.ios), iosAppId);
    });

    test('other platforms have no id', () {
      expect(
        () => telemetryAppId(TelemetryPlatform.linux),
        throwsArgumentError,
      );
    });
  });

  group('telemetryPlatform', () {
    test('only the phone apps are covered', () {
      expect(
        telemetryPlatform(TargetPlatform.android, isWeb: false),
        TelemetryPlatform.android,
      );
      expect(
        telemetryPlatform(TargetPlatform.iOS, isWeb: false),
        TelemetryPlatform.ios,
      );
      for (final other in [
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
        TargetPlatform.fuchsia,
      ]) {
        expect(telemetryPlatform(other, isWeb: false), isNull);
      }
    });

    test('the browser is never covered, whatever the target platform', () {
      expect(telemetryPlatform(TargetPlatform.android, isWeb: true), isNull);
      expect(telemetryPlatform(TargetPlatform.iOS, isWeb: true), isNull);
    });
  });

  group('telemetryEnvironment', () {
    test('flavors and debug builds never count as production', () {
      expect(
        telemetryEnvironment(flavor: 'staging', isDebug: false),
        TelemetryEnvironment.staging,
      );
      expect(
        telemetryEnvironment(flavor: 'development', isDebug: false),
        TelemetryEnvironment.development,
      );
      expect(
        telemetryEnvironment(flavor: null, isDebug: true),
        TelemetryEnvironment.development,
      );
      expect(
        telemetryEnvironment(flavor: 'production', isDebug: false),
        TelemetryEnvironment.production,
      );
      expect(
        telemetryEnvironment(flavor: null, isDebug: false),
        TelemetryEnvironment.production,
      );
    });
  });

  test('the app version is split so the service accepts both parts', () {
    expect(splitAppVersion('1.11.0+15'), (version: '1.11.0', build: '15'));
    expect(splitAppVersion('2.0.0'), (version: '2.0.0', build: null));
    expect(splitAppVersion('2.0.0+'), (version: '2.0.0', build: null));
  });
}
