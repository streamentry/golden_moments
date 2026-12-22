import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _usual = [
  'In the garden',
  'Kitchen',
  'At the seaside',
  'Music',
  'Animals',
  'Cars and travel',
  'Home life',
  'Work and trades',
];

Future<void> _pump(WidgetTester tester) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MomentsThemePickerPage(activity: MomentsThemeActivity.picturePairs),
    ),
  );
  await tester.pumpAndSettle();
}

/// The theme headings of the scene list, top to bottom.
List<String> _headings(WidgetTester tester) {
  final found = [
    for (final name in _usual)
      (name, tester.getTopLeft(find.text(name, skipOffstage: false)).dy),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  return [for (final f in found) f.$1];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MomentsFirstRunStore.lastKnownInterests = const [];
  });

  testWidgets('with no interests the order is the usual one', (tester) async {
    await _pump(tester);
    expect(_headings(tester), _usual);
  });

  testWidgets('chosen interests come first, then the rest as usual', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'moments_interests_v1': ['music', 'animals'],
    });
    await _pump(tester);
    expect(_headings(tester), [
      'Music',
      'Animals',
      'In the garden',
      'Kitchen',
      'At the seaside',
      'Cars and travel',
      'Home life',
      'Work and trades',
    ]);
  });

  testWidgets('unknown ids in the saved list change nothing', (tester) async {
    SharedPreferences.setMockInitialValues({
      'moments_interests_v1': ['nonsense'],
    });
    await _pump(tester);
    expect(_headings(tester), _usual);
  });
}
