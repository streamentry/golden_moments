import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_consent_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('TelemetryConsentStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('the answer is yes until the person says no (default on)', () async {
      expect(TelemetryConsentStore.defaultConsent, isTrue);
      expect(await const TelemetryConsentStore().load(), isTrue);
    });

    test('a no is saved and read back, and a yes replaces it', () async {
      const store = TelemetryConsentStore();
      expect(await store.save(consent: false), isTrue);
      expect(await store.load(), isFalse);
      expect(await store.save(consent: true), isTrue);
      expect(await store.load(), isTrue);
    });

    test('a value that is not a plain bool counts as no', () async {
      for (final junk in <Object>['true', 1, 'yes', 'false']) {
        SharedPreferences.setMockInitialValues({
          TelemetryConsentStore.key: junk,
        });
        expect(await const TelemetryConsentStore().load(), isFalse);
      }
    });
  });
}
