import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_picker_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// The names on the four cards, in place order.
List<String> _shown(WidgetTester tester) => [
  for (var i = 0; i < 4; i++)
    tester
        .widget<Text>(
          find
              .descendant(
                of: find.byKey(ValueKey('theme-card-$i')),
                matching: find.byType(Text),
              )
              .last,
        )
        .data!,
];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MomentsFirstRunStore.lastKnownInterests = const [];
  });

  testWidgets('with no interests the order is the usual one', (tester) async {
    await _pump(tester);
    expect(_shown(tester), [
      'In the garden',
      'Kitchen',
      'At the seaside',
      'Music',
    ]);
    await tester.tap(find.text('More themes'));
    await tester.pump();
    expect(_shown(tester), [
      'Animals',
      'Cars and travel',
      'Home life',
      'Work and trades',
    ]);
  });

  testWidgets('chosen interests come first, then the rest as usual', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'moments_interests_v1': ['music', 'animals'],
    });
    await _pump(tester);
    expect(_shown(tester), ['Music', 'Animals', 'In the garden', 'Kitchen']);
    // Nothing is left out: the next set holds the other four.
    await tester.tap(find.text('More themes'));
    await tester.pump();
    expect(_shown(tester), [
      'At the seaside',
      'Cars and travel',
      'Home life',
      'Work and trades',
    ]);
  });

  testWidgets('a single interest leads the first set', (tester) async {
    SharedPreferences.setMockInitialValues({
      'moments_interests_v1': ['travel'],
    });
    await _pump(tester);
    expect(_shown(tester).first, 'Cars and travel');
    expect(_shown(tester), hasLength(4));
  });

  testWidgets('unknown ids in the saved list change nothing', (tester) async {
    SharedPreferences.setMockInitialValues({
      'moments_interests_v1': ['nonsense'],
    });
    await _pump(tester);
    expect(_shown(tester).first, 'In the garden');
  });
}
