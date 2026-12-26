import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const _store = GentlePreferencesStore();

bool _selected(WidgetTester tester, String label) =>
    tester
        .getSemantics(find.bySemanticsLabel(label))
        .flagsCollection
        .isSelected ==
    Tristate.isTrue;

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows the Contrast group with two choices', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpCarer(tester, const MomentsDisplayPage());
    expect(find.text('Display'), findsOneWidget);
    // Back names the real parent page, not "Settings".
    expect(find.text('Language · Display · Privacy'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(find.text('Contrast'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);
    expect(find.text('Higher contrast'), findsOneWidget);
    expect(_selected(tester, 'Standard'), isTrue);
    expect(_selected(tester, 'Higher contrast'), isFalse);
    // Text size and sound are not part of this page.
    expect(find.textContaining('Text size'), findsNothing);
    expect(find.textContaining('Sound'), findsNothing);
    handle.dispose();
  });

  testWidgets('Higher contrast is saved and applied to the whole app', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final setting = await pumpCarer(tester, const MomentsDisplayPage());
    await tester.tap(find.text('Higher contrast'));
    await tester.pumpAndSettle();
    expect((await _store.load()).highContrast, isTrue);
    expect(setting.enabled, isTrue);
    expect(_selected(tester, 'Higher contrast'), isTrue);
    expect(_selected(tester, 'Standard'), isFalse);
    handle.dispose();
  });

  testWidgets('Standard turns it off again', (tester) async {
    await _store.save(const GentlePreferences(highContrast: true));
    final setting = await pumpCarer(
      tester,
      const MomentsDisplayPage(),
      contrast: HighContrastSetting(initial: true),
    );
    await tester.tap(find.text('Standard'));
    await tester.pumpAndSettle();
    expect((await _store.load()).highContrast, isFalse);
    expect(setting.enabled, isFalse);
  });

  testWidgets('changing contrast keeps the other comfort choices', (
    tester,
  ) async {
    await _store.save(const GentlePreferences(pairs: 3, keepVisible: false));
    await pumpCarer(tester, const MomentsDisplayPage());
    await tester.tap(find.text('Higher contrast'));
    await tester.pumpAndSettle();
    final saved = await _store.load();
    expect(
      (saved.pairs, saved.keepVisible, saved.highContrast),
      (3, false, true),
    );
  });

  testWidgets('Vietnamese copy is used', (tester) async {
    await pumpCarer(
      tester,
      const MomentsDisplayPage(),
      locale: const Locale('vi'),
    );
    expect(find.text('Hiển thị'), findsOneWidget);
    expect(find.text('Độ tương phản'), findsOneWidget);
    expect(find.text('Chuẩn'), findsOneWidget);
    expect(find.text('Tương phản cao'), findsOneWidget);
  });

  testWidgets('no capitals anywhere', (tester) async {
    await pumpCarer(tester, const MomentsDisplayPage());
    expectNoAllCapsText(tester);
  });

  for (final size in carerSizes) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('no overflow at ${size.width}x${size.height} ×$scale', (
        tester,
      ) async {
        await pumpCarer(
          tester,
          const MomentsDisplayPage(),
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
