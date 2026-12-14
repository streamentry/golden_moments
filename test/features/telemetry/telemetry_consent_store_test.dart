import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_consent_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('TelemetryConsentStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('the answer is no until the person says yes', () async {
      expect(await const TelemetryConsentStore().load(), isFalse);
    });

    test('a yes is saved and read back, and a no replaces it', () async {
      const store = TelemetryConsentStore();
      expect(await store.save(consent: true), isTrue);
      expect(await store.load(), isTrue);
      expect(await store.save(consent: false), isTrue);
      expect(await store.load(), isFalse);
    });

    test('a value that is not a plain true counts as no', () async {
      for (final junk in <Object>['true', 1, 'yes']) {
        SharedPreferences.setMockInitialValues({
          TelemetryConsentStore.key: junk,
        });
        expect(await const TelemetryConsentStore().load(), isFalse);
      }
    });
  });
}
