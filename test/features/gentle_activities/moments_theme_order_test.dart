import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _usual = [
  'Animals',
  'Cars and travel',
  'Food',
  'Music',
  'Flowers',
  'Places',
  'Home life',
  'Work and trades',
];

Future<void> _pump(WidgetTester tester) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MomentsThemePickerPage(
        activity: MomentsThemeActivity.picturePairs,
        // No family photos: files are not read in these tests.
        photoDirectory: () async =>
            Directory('${Directory.systemTemp.path}/golden-moments-none'),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // Painted has all eight themes, and the scenes one by one.
  await tester.tap(find.text('Painted'));
  await tester.pumpAndSettle();
}

/// The names on the cards, four at a time, until the last ones.
Future<List<String>> _cards(WidgetTester tester) async {
  final names = <String>[];
  while (true) {
    names.addAll([
      for (final card in tester.widgetList<MomentsThemeCard>(
        find.byType(MomentsThemeCard),
      ))
        card.label,
    ]);
    if (find.text('First themes').evaluate().isNotEmpty) return names;
    await tester.tap(find.text('More themes'));
    await tester.pumpAndSettle();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MomentsFirstRunStore.lastKnownInterests = const [];
  });

  testWidgets('with no interests the order is the usual one, and the same '
      'at every visit', (tester) async {
    for (var visit = 0; visit < 2; visit++) {
      await _pump(tester);
      expect(await _cards(tester), [..._usual, 'Painted scenes']);
    }
  });

  testWidgets('chosen interests come first, then the rest as usual', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'moments_interests_v1': ['music', 'garden'],
    });
    await _pump(tester);
    expect(await _cards(tester), [
      'Music',
      'Flowers',
      'Animals',
      'Cars and travel',
      'Food',
      'Places',
      'Home life',
      'Work and trades',
      'Painted scenes',
    ]);
  });

  testWidgets('unknown ids in the saved list change nothing', (tester) async {
    SharedPreferences.setMockInitialValues({
      'moments_interests_v1': ['nonsense'],
    });
    await _pump(tester);
    expect(await _cards(tester), [..._usual, 'Painted scenes']);
  });
}
