import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_language_page.dart';
import 'package:golden_moments/l10n/app_language.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:golden_moments/shared/native/gm_native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const _channel = MethodChannel('golden_moments/native');

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<AppLanguage> open(
    WidgetTester tester, {
    AppLanguage? language,
    GmNative native = const GmNative(supportedOverride: false),
    Locale locale = const Locale('en'),
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    final chosen = language ?? AppLanguage();
    await pumpCarer(
      tester,
      MomentsLanguagePage(native: native),
      size: size,
      textScale: textScale,
      locale: locale,
      wrap: (app) => ChangeNotifierProvider.value(value: chosen, child: app),
    );
    return chosen;
  }

  List<String> titles(WidgetTester tester) => [
    for (final row in tester.widgetList<MomentsCarerRow>(
      find.byType(MomentsCarerRow),
    ))
      row.title,
  ];

  testWidgets('the device language and the one in use stand first', (
    tester,
  ) async {
    await open(tester, language: AppLanguage(initial: const Locale('de')));
    expect(titles(tester).take(3), [
      "Use this device's language",
      'Deutsch',
      'Afaan Oromoo',
    ]);
    final device = tester.widget<MomentsCarerRow>(
      find.byKey(const ValueKey('language-device')),
    );
    expect(device.subtitle, 'English');
    expect(device.selected, isFalse);
    expect(find.text('All languages'), findsOneWidget);
  });

  testWidgets('following the device adds no second row', (tester) async {
    await open(tester);
    expect(find.byKey(const ValueKey('language-chosen')), findsNothing);
  });

  testWidgets('either name finds a language; clearing shows all', (
    tester,
  ) async {
    final language = await open(tester);
    final all = titles(tester).length;
    for (final query in ['ger', 'DEUT']) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pumpAndSettle();
      expect(titles(tester), ['Deutsch'], reason: query);
      expect(find.text('1 language'), findsOneWidget);
    }
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();
    expect(language.locale, const Locale('de'));
    await tester.tap(find.byTooltip('Clear the search'));
    await tester.pumpAndSettle();
    expect(titles(tester).length, all + 1);
  });

  testWidgets('nothing found says what to do', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'klingon');
    await tester.pumpAndSettle();
    expect(find.text('No language found'), findsOneWidget);
    expect(titles(tester), isEmpty);
  });

  testWidgets('names come in the language of the app from the system', (
    tester,
  ) async {
    final asked = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      asked.add((call.arguments as Map)['in']);
      return {'de': 'Tiếng Đức'};
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        _channel,
        null,
      ),
    );
    await open(
      tester,
      native: const GmNative(supportedOverride: true),
      locale: const Locale('vi'),
    );
    expect(asked, ['vi']);
    expect(find.text('Tiếng Đức'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'duc');
    await tester.pumpAndSettle();
    expect(titles(tester), ['Deutsch']);
  });

  testWidgets('fits every screen, large text and right to left', (
    tester,
  ) async {
    for (final size in carerSizes) {
      for (final scale in [1.0, 2.0]) {
        for (final code in ['en', 'de', 'ar']) {
          await tester.pumpWidget(const SizedBox());
          await open(
            tester,
            language: AppLanguage(initial: Locale(code)),
            size: size,
            textScale: scale,
            locale: Locale(code),
          );
          expect(tester.takeException(), isNull, reason: '$size $scale $code');
          await tester.enterText(find.byType(TextField), 'zzz');
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$size $scale $code');
        }
      }
    }
  });
}
