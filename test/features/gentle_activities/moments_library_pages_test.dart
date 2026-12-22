import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_library_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const String _key = ScenePreferences.storageKey;
const _saved =
    '{"v":1,"favorites":["seaside-harbour","seaside-cliff"],'
    '"hidden":["seaside-cliff"]}';

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  var shown = 0;
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) {
    shown = 0;
    return pumpCarer(
      tester,
      MomentsLibraryPage(onShownChanged: () => shown++),
      size: size,
      textScale: textScale,
      locale: locale,
    );
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Finder heart(String name) => find.bySemanticsLabel('Favorite, $name');
  Future<ScenePreferences> saved() async =>
      (await const ScenePreferencesStore().load()).preferences;
  MomentsCarerSwitchRow row(WidgetTester tester, String title) =>
      tester.widget(find.widgetWithText(MomentsCarerSwitchRow, title));

  testWidgets('says how many are favorites, hidden and in each theme', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({_key: _saved});
    await open(tester);
    final rows = tester.widgetList<MomentsCarerRow>(
      find.byType(MomentsCarerRow),
    );
    // The hidden favorite is not counted.
    expect(
      [for (final row in rows) (row.title, row.value)],
      [('Favorites', '1 picture'), ('Hidden', '1 picture')],
    );
    expect(find.byType(MomentsThemeTile), findsNWidgets(8));
    expect(find.text('6 pictures, 1 hidden'), findsOneWidget);
  });

  testWidgets('the heart marks a favorite, and the player finds it first', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.text('At the seaside'));
    await tap(tester, heart('Sandy beach'));
    expect((await saved()).favorites, {'seaside-beach'});
    expect(shown, 0);

    await tester.pumpWidget(const SizedBox());
    await pumpCarer(
      tester,
      const MomentsThemePickerPage(activity: MomentsThemeActivity.lookTogether),
    );
    expect(find.text('Favorites'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('favorite-seaside-beach')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('scene-seaside-beach')), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Favorites')).dy,
      lessThan(tester.getTopLeft(find.text('In the garden')).dy),
    );
  });

  testWidgets('hiding locks the favorite switch but keeps the choice', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({_key: _saved});
    await open(tester);
    await tap(tester, find.text('At the seaside'));
    await tap(tester, find.text('Fishing harbor'));
    await tap(tester, find.text('Show in activities'));
    expect(shown, 1);
    expect(row(tester, 'Favorite').onChanged, isNull);
    expect(row(tester, 'Favorite').value, isFalse);
    expect((await saved()).hidden, {'seaside-cliff', 'seaside-harbour'});
    await tap(tester, find.text('Show in activities'));
    expect(row(tester, 'Favorite').value, isTrue);
    expect(shown, 2);
  });

  testWidgets('the last four pictures cannot be hidden', (tester) async {
    final ids = [for (final s in momentsScenes) '"${s.id}"'];
    SharedPreferences.setMockInitialValues({
      _key: '{"v":1,"favorites":[],"hidden":[${ids.skip(4).join(',')}]}',
    });
    await open(tester);
    await tap(tester, find.text('In the garden'));
    await tap(tester, find.text(momentsScenes.first.name(_l10n(tester))));
    expect(row(tester, 'Show in activities').onChanged, isNull);
    expect(row(tester, 'Show in activities').value, isTrue);
    expect(find.textContaining('At least 4 pictures stay on'), findsOneWidget);
  });

  testWidgets('a favorite taken off stays in place until the page is left', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({_key: _saved});
    await open(tester);
    await tap(tester, find.text('Favorites'));
    await tap(tester, heart('Fishing harbor'));
    expect(find.byType(MomentsPictureCard), findsOneWidget);
    expect((await saved()).favorites, {'seaside-cliff'});
    await tap(tester, find.text('Picture library'));
    await tap(tester, find.text('Favorites'));
    expect(find.byType(MomentsPictureCard), findsNothing);
    expect(find.textContaining('No favorites yet.'), findsOneWidget);
  });

  testWidgets('Show again brings a hidden picture back', (tester) async {
    SharedPreferences.setMockInitialValues({_key: _saved});
    await open(tester);
    await tap(tester, find.text('Hidden'));
    await tap(tester, find.bySemanticsLabel('Show again, Clifftop'));
    expect(find.textContaining('Nothing is hidden.'), findsOneWidget);
    expect((await saved()).hidden, isEmpty);
    expect(shown, 1);
  });

  testWidgets('choices that cannot be read are kept until cleared', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({_key: 'not json'});
    await open(tester);
    final prefs = await SharedPreferences.getInstance();
    expect(find.textContaining('could not be read.'), findsOneWidget);
    // Neither list opens, and no switch or heart can be used.
    await tap(tester, find.text('Favorites'));
    expect(find.text('Themes'), findsOneWidget);
    await tap(tester, find.text('At the seaside'));
    expect(heart('Sandy beach'), findsNothing);
    await tap(tester, find.text('Sandy beach'));
    expect(row(tester, 'Favorite').onChanged, isNull);
    expect(row(tester, 'Show in activities').onChanged, isNull);
    await tap(tester, find.text('At the seaside').first);
    await tap(tester, find.text('Picture library'));
    // Cancel keeps it.
    await tap(tester, find.text('Clear these choices'));
    await tap(tester, find.text('Cancel'));
    expect(prefs.getString(_key), 'not json');
    await tap(tester, find.text('Clear these choices'));
    await tap(tester, find.text('Clear these choices').last);
    expect(find.text('Favorites and hidden pictures cleared.'), findsOneWidget);
    expect(prefs.get(_key), isNull);
    expect(shown, 1);
  });

  for (final size in carerSizes) {
    for (final locale in const [Locale('de'), Locale('ar')]) {
      testWidgets('holds at 200% text at $size in $locale', (tester) async {
        SharedPreferences.setMockInitialValues({_key: _saved});
        await open(tester, size: size, textScale: 2, locale: locale);
        expect(tester.takeException(), isNull);
        final cards = find.byType(MomentsThemeTile);
        expect(
          tester.getTopLeft(cards.at(1)).dy,
          greaterThan(tester.getBottomLeft(cards.first).dy),
        );
      });
    }
  }

  testWidgets('cards of a row are equally tall', (tester) async {
    await open(tester, size: const Size(1180, 820));
    final cards = find.byType(MomentsThemeTile);
    expect(tester.getSize(cards.at(0)), tester.getSize(cards.at(2)));
    expect(
      tester.getTopLeft(cards.at(0)).dy,
      tester.getTopLeft(cards.at(2)).dy,
    );
  });
}

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(Scaffold).last));
