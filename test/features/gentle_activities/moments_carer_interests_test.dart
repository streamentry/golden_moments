import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_area_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const _store = MomentsFirstRunStore();

Widget _area() =>
    MomentsCarerAreaPage(onOtherActivities: () {}, countPhotos: () async => 0);

Future<void> _pumpPage(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
}) => pumpCarer(
  tester,
  const MomentsInterestsPage(),
  size: size,
  textScale: textScale,
  locale: locale,
);

SemanticsNode _node(WidgetTester tester, String label) =>
    tester.getSemantics(find.bySemanticsLabel(label));

bool _selected(WidgetTester tester, String label) =>
    _node(tester, label).flagsCollection.isSelected == Tristate.isTrue;

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MomentsFirstRunStore.lastKnownInterests = const [];
  });

  group('the row', () {
    testWidgets('says None before anything is chosen', (tester) async {
      await pumpCarer(tester, _area());
      expect(find.text('Their interests'), findsOneWidget);
      // Family photos and Their interests both say None.
      expect(find.text('None'), findsNWidgets(2));
    });

    testWidgets('says how many are chosen', (tester) async {
      await _store.saveInterests(['music', 'animals', 'garden']);
      await pumpCarer(tester, _area());
      expect(find.text('3 chosen'), findsOneWidget);
    });

    testWidgets('sits in the Play group, after Conversation ideas', (
      tester,
    ) async {
      await pumpCarer(tester, _area());
      final ideas = tester.getTopLeft(find.text('Conversation ideas')).dy;
      final interests = tester.getTopLeft(find.text('Their interests')).dy;
      final photos = tester.getTopLeft(find.text('Family photos')).dy;
      expect(interests, greaterThan(ideas));
      expect(interests, lessThan(photos));
    });

    testWidgets('opens the page and shows the new count on return', (
      tester,
    ) async {
      await pumpCarer(tester, _area());
      await _tap(tester, 'Their interests');
      expect(find.byType(MomentsInterestsPage), findsOneWidget);
      await _tap(tester, 'Music');
      // The back link at the top start.
      await _tap(tester, 'Carer area');
      expect(find.byType(MomentsInterestsPage), findsNothing);
      expect(find.text('1 chosen'), findsOneWidget);
    });
  });

  group('the page', () {
    testWidgets('shows the title, the line, the back link and six tiles', (
      tester,
    ) async {
      await _pumpPage(tester);
      expect(find.text('Their interests'), findsOneWidget);
      expect(find.text('Choose any. Their themes come first.'), findsOneWidget);
      expect(find.text('Carer area'), findsOneWidget);
      for (final text in [
        'Animals',
        'Garden',
        'Food, cooking',
        'Cars, travel',
        'Music',
        'Home life',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // Changes save as they are made: there is nothing to confirm.
      expect(find.textContaining('Continue'), findsNothing);
      expect(find.text('Skip'), findsNothing);
    });

    testWidgets('starts from what is saved', (tester) async {
      await _store.saveInterests(['travel']);
      await _pumpPage(tester);
      expect(_selected(tester, 'Cars, travel'), isTrue);
      expect(_selected(tester, 'Music'), isFalse);
    });

    testWidgets('each tap saves at once, on and off', (tester) async {
      await _pumpPage(tester);
      await _tap(tester, 'Music');
      expect(_selected(tester, 'Music'), isTrue);
      expect(await _store.loadInterests(), ['music']);
      await _tap(tester, 'Animals');
      // Kept in the order the tiles are shown.
      expect(await _store.loadInterests(), ['animals', 'music']);
      await _tap(tester, 'Music');
      expect(_selected(tester, 'Music'), isFalse);
      expect(await _store.loadInterests(), ['animals']);
    });

    testWidgets('tiles keep their size when chosen', (tester) async {
      await _pumpPage(tester);
      final tile = find.byKey(const ValueKey('interest-garden'));
      final before = tester.getSize(tile);
      await _tap(tester, 'Garden');
      expect(tester.getSize(tile), before);
    });

    testWidgets('is written in Vietnamese', (tester) async {
      await _pumpPage(tester, locale: const Locale('vi'));
      expect(find.text('Sở thích của họ'), findsOneWidget);
      expect(
        find.text('Chọn bao nhiêu cũng được. Chủ đề họ thích sẽ hiện trước.'),
        findsOneWidget,
      );
      expect(find.text('Ăn uống, nấu nướng'), findsOneWidget);
    });

    for (final size in carerSizes) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('no overflow at ${size.width}x${size.height} ×$scale', (
          tester,
        ) async {
          await _store.saveInterests(['music', 'animals']);
          await _pumpPage(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          expectNoAllCapsText(tester);
        });
      }
    }
  });
}
