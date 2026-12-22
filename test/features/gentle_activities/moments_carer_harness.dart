import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/l10n/fallback_localizations.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The shipped Moments families, so wrapping and overflow are measured with
/// real glyph widths rather than the wide square test font.
Future<void> loadMomentsFonts() async {
  final atkinson = FontLoader(gmMFontFamily)
    ..addFont(
      rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
    );
  final charis = FontLoader(gmMDisplayFontFamily)
    ..addFont(rootBundle.load('assets/fonts/Charis-Bold.ttf'));
  await Future.wait([atkinson.load(), charis.load()]);
}

/// Screen sizes every carer screen is checked at, as (width, height).
const carerSizes = [
  Size(320, 568),
  Size(375, 667),
  Size(390, 844),
  Size(820, 1180),
  Size(1180, 820),
];

/// Pumps [home] in the carer look at [size] and [textScale].
Future<HighContrastSetting> pumpCarer(
  WidgetTester tester,
  Widget home, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
  HighContrastSetting? contrast,
  bool settle = true,
  Widget Function(Widget app)? wrap,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  final setting = contrast ?? HighContrastSetting();
  final app = MediaQuery(
    data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...fallbackLocalizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.carer,
      ),
      home: home,
    ),
  );
  await tester.pumpWidget(
    ChangeNotifierProvider<HighContrastSetting?>.value(
      value: setting,
      child: wrap == null ? app : wrap(app),
    ),
  );
  // A screen whose picture is still loading shows moving dots.
  settle ? await tester.pumpAndSettle() : await tester.pump();
  return setting;
}

/// Every text on screen that has letters is written in sentence case, never
/// in capitals.
void expectNoAllCapsText(WidgetTester tester) {
  for (final text in tester.widgetList<Text>(find.byType(Text))) {
    final data = text.data;
    if (data == null || !RegExp(r'\p{L}', unicode: true).hasMatch(data)) {
      continue;
    }
    expect(data, isNot(data.toUpperCase()), reason: '"$data" is all capitals');
  }
}
