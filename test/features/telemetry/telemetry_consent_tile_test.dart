import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/telemetry/app_telemetry.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_consent_store.dart';
import 'package:golden_moments/features/telemetry/presentation/telemetry_consent_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'telemetry_test_support.dart';

Widget _host(AppTelemetry telemetry, {double textScale = 1}) =>
    ChangeNotifierProvider.value(
      value: telemetry,
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: const Scaffold(
            body: SingleChildScrollView(
              child: TelemetryConsentTile(
                title: 'Share anonymous usage statistics',
                subtitle: 'Counts app opens.',
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows nothing where telemetry is unavailable', (tester) async {
    await tester.pumpWidget(_host(AppTelemetry.unavailable()));
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.text('Share anonymous usage statistics'), findsNothing);
  });

  testWidgets('is on by default, turns off and on, and saves each answer', (
    tester,
  ) async {
    final built = (await tester.runAsync(buildTelemetry))!;
    await tester.pumpWidget(_host(built.telemetry));
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );

    await tester.tap(find.byType(SwitchListTile));
    await tester.runAsync(settle);
    await tester.pump();
    expect(built.telemetry.isEnabled, isFalse);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
    expect(prefs.getBool(TelemetryConsentStore.key), isFalse);

    await tester.tap(find.byType(SwitchListTile));
    await tester.runAsync(settle);
    await tester.pump();
    expect(built.telemetry.isEnabled, isTrue);
    expect(prefs.getBool(TelemetryConsentStore.key), isTrue);
  });

  testWidgets('keeps a 48 point target and fits at 200% text', (tester) async {
    final built = (await tester.runAsync(buildTelemetry))!;
    await tester.pumpWidget(_host(built.telemetry, textScale: 2));
    expect(tester.takeException(), isNull);
    final size = tester.getSize(find.byType(SwitchListTile));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('the screen reader hears the label, the state and a toggle', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final built = (await tester.runAsync(buildTelemetry))!;
    await tester.pumpWidget(_host(built.telemetry));
    expect(
      tester.getSemantics(find.byType(SwitchListTile)),
      isSemantics(
        label: 'Share anonymous usage statistics\nCounts app opens.',
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    handle.dispose();
  });
}
