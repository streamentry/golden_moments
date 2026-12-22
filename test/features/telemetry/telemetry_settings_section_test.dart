import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_home_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/help_privacy_page.dart';
import 'package:golden_moments/features/telemetry/app_telemetry.dart';
import 'package:golden_moments/features/telemetry/data/telemetry_consent_store.dart';
import 'package:golden_moments/features/telemetry/presentation/telemetry_settings_section.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/home_menu.dart';
import 'telemetry_test_support.dart';

const _title = 'Share anonymous usage statistics';

Widget _app(Widget home, {AppTelemetry? telemetry, double textScale = 1}) {
  final app = MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: gmBuildTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: home,
  );
  return telemetry == null
      ? app
      : ChangeNotifierProvider.value(value: telemetry, child: app);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('TelemetrySettingsSection', () {
    testWidgets('is hidden when no telemetry is provided at all', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const Scaffold(body: TelemetrySettingsSection())),
      );
      expect(find.text(_title), findsNothing);
      expect(find.byType(SwitchListTile), findsNothing);
    });

    testWidgets('is hidden in a build without config', (tester) async {
      await tester.pumpWidget(
        _app(
          const Scaffold(body: TelemetrySettingsSection()),
          telemetry: AppTelemetry.unavailable(),
        ),
      );
      expect(find.text(_title), findsNothing);
      expect(find.text('Usage statistics'), findsNothing);
    });

    testWidgets('says plainly what is sent and what never is, switch on', (
      tester,
    ) async {
      final built = (await tester.runAsync(buildTelemetry))!;
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: SingleChildScrollView(child: TelemetrySettingsSection()),
          ),
          telemetry: built.telemetry,
        ),
      );
      expect(find.text('Usage statistics'), findsOneWidget);
      expect(find.text(_title), findsOneWidget);
      expect(
        find.textContaining('anonymous usage statistics to our own server'),
        findsOneWidget,
      );
      expect(find.textContaining('not linked to you'), findsOneWidget);
      expect(find.textContaining('not used for tracking'), findsOneWidget);
      expect(
        find.textContaining('never include anything you write or choose'),
        findsOneWidget,
      );
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
    });

    testWidgets('fits at 200% text with the switch still reachable', (
      tester,
    ) async {
      final built = (await tester.runAsync(buildTelemetry))!;
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: SingleChildScrollView(child: TelemetrySettingsSection()),
          ),
          telemetry: built.telemetry,
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(SwitchListTile)).height,
        greaterThanOrEqualTo(gmTargetMin),
      );
    });
  });

  group('where the switch lives', () {
    testWidgets('Help and privacy shows it, on, and turning it off sticks', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(480, 4000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final built = (await tester.runAsync(buildTelemetry))!;
      await tester.pumpWidget(
        _app(const HelpPrivacyPage(), telemetry: built.telemetry),
      );
      expect(find.text(_title), findsOneWidget);
      expect(built.telemetry.isEnabled, isTrue);

      await tester.tap(find.text(_title));
      await tester.runAsync(settle);
      await tester.pump();
      expect(built.telemetry.isEnabled, isFalse);
      final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
      expect(prefs.getBool(TelemetryConsentStore.key), isFalse);
      expect(built.transport.batches, isEmpty);
    });

    testWidgets('Help and privacy has no switch in a build without config', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(480, 4000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(const HelpPrivacyPage(), telemetry: AppTelemetry.unavailable()),
      );
      expect(find.text(_title), findsNothing);
      expect(find.text('Help and privacy'), findsOneWidget);
    });

    testWidgets('the guide sheet on Home shows it', (tester) async {
      await tester.binding.setSurfaceSize(const Size(480, 4000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final built = (await tester.runAsync(buildTelemetry))!;
      await tester.pumpWidget(
        _app(const GentleHomePage(), telemetry: built.telemetry),
      );
      await tapHomeMenuItem(tester, 'Guide and privacy');
      await tester.pumpAndSettle();
      expect(find.text(_title), findsOneWidget);
      expect(find.text('More help and privacy'), findsOneWidget);
      // The redesigned Home has no guide sheet; there the switch is on the
      // carer area's Privacy page (moments_carer_info_pages_test.dart).
    }, skip: gmRedesign);
  });
}
