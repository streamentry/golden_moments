import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_config.dart';

import 'telemetry_test_support.dart';

void main() {
  group('TelemetryConfig', () {
    test('a build given no --dart-define values has no telemetry', () {
      // `flutter test` passes none, so this is the default shipped state.
      expect(TelemetryConfig.fromBuild.isUsable, isFalse);
      expect(TelemetryConfig.fromBuild.endpoint, isEmpty);
      expect(TelemetryConfig.fromBuild.key, isEmpty);
      expect(TelemetryConfig.fromBuild.kid, TelemetryConfig.defaultKid);
    });

    test('a complete, well formed set is usable', () {
      expect(testConfig.isUsable, isTrue);
    });

    test('plain http is refused', () {
      const config = TelemetryConfig(
        endpoint: 'http://telemetry.example.test',
        key: testKey,
        kid: 'v1',
      );
      expect(config.isUsable, isFalse);
    });

    test('a missing host is refused', () {
      const config = TelemetryConfig(
        endpoint: 'https://',
        key: testKey,
        kid: 'v1',
      );
      expect(config.isUsable, isFalse);
    });

    test('a key that is not 32 bytes of base64url is refused', () {
      for (final key in ['', 'short', '!!!', '${testKey}AAAA']) {
        final config = TelemetryConfig(
          endpoint: 'https://telemetry.example.test',
          key: key,
          kid: 'v1',
        );
        expect(config.isUsable, isFalse, reason: 'key "$key"');
      }
    });

    test('a key id outside the service pattern is refused', () {
      for (final kid in ['', 'has space', 'a' * 33]) {
        final config = TelemetryConfig(
          endpoint: 'https://telemetry.example.test',
          key: testKey,
          kid: kid,
        );
        expect(config.isUsable, isFalse, reason: 'kid "$kid"');
      }
    });
  });
}
