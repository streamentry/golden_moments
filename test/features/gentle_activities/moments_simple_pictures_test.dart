import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/board_pictures.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/l10n/fallback_localizations.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

int _alike(Iterable<String> ids) {
  final board = ids.toSet();
  return [
    for (final group in momentsLookAlikes)
      max(0, group.intersection(board).length - 1),
  ].fold(0, (a, b) => a + b);
}

Future<void> _open(
  WidgetTester tester,
  MomentsThemeActivity activity, {
  Size size = const Size(390, 844),
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...fallbackLocalizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.player,
      ),
      home: MomentsThemePickerPage(
        activity: activity,
        clock: () => DateTime(2026, 12, 25),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the pictures of a board', () {
    for (final theme in momentsThemes) {
      test('${theme.id}: every count its set can fill, no picture twice', () {
        for (final wanted in momentsPairChoices(tablet: true)) {
          final pairs = momentsPairsFor(
            wanted,
            tablet: true,
            available: theme.pictures.length,
          );
          expect(pairs, greaterThanOrEqualTo(min(wanted, 8)));
          for (var seed = 0; seed < 20; seed++) {
            final board = momentsDifferentPictures(
              [...theme.pictures]..shuffle(Random(seed)),
              pairs,
            );
            expect(board, hasLength(pairs));
            expect({for (final p in board) p.id}, hasLength(pairs));
          }
        }
      });
    }

    test('things easily taken for one another are kept apart', () {
      final animals = momentsThemes.firstWhere((t) => t.id == 'animals');
      for (var seed = 0; seed < 50; seed++) {
        final board = momentsDifferentPictures(
          [...animals.pictures]..shuffle(Random(seed)),
          12,
        );
        expect(_alike(board.map((p) => p.id)), 0, reason: 'seed $seed');
      }
    });

    test('every look-alike is a picture the app has', () {
      final ids = {
        for (final t in momentsThemes) ...t.pictureIds,
        for (final s in momentsScenes) ...[...s.round1, ...s.round2],
        for (final t in momentsThemes)
          for (final p in t.photoStylePictures) p.id,
      };
      for (final group in momentsLookAlikes) {
        expect(ids, containsAll(group));
      }
    });
  });

  group('a painted scene', () {
    test('fills every count in both rounds, its own things first', () {
      for (final scene in momentsScenes) {
        for (final round in [1, 2]) {
          for (final pairs in momentsPairChoices(tablet: true)) {
            final board = momentsRoundPictures(scene, round, pairs, 7);
            final why = '${scene.id}, round $round, $pairs pairs';
            expect(board, hasLength(pairs), reason: why);
            expect(
              {for (final p in board) p.asset},
              hasLength(pairs),
              reason: why,
            );
          }
        }
      }
    });

    test('pictures of a scene the carer hid never fill a board', () {
      final scene = momentsScenes.first;
      final other = momentsScenes[1];
      for (var seed = 0; seed < 20; seed++) {
        final board = momentsRoundPictures(
          scene,
          1,
          12,
          seed,
          hidden: (s) => s.id == other.id,
        );
        expect(board.where((p) => p.asset!.contains(other.id)), isEmpty);
      }
    });
  });

  testWidgets('Picture pairs offers simple pictures under every theme', (
    tester,
  ) async {
    await _open(tester, MomentsThemeActivity.picturePairs);
    for (final theme in momentsThemes) {
      expect(
        find.byKey(ValueKey('simple-${theme.id}'), skipOffstage: false),
        findsOneWidget,
      );
    }
    expect(find.text('Simple pictures'), findsWidgets);
  });

  testWidgets('Look together does not', (tester) async {
    await _open(tester, MomentsThemeActivity.lookTogether);
    expect(find.text('Simple pictures', skipOffstage: false), findsNothing);
  });

  // The Moments board is chosen when the app is built with
  // --dart-define=GM_REDESIGN=true, so these run in that build.
  for (final (size, counts) in const [
    (Size(390, 844), [4, 6, 8, 12, 16]),
    (Size(834, 1210), [24]),
    (Size(1210, 834), [24]),
  ]) {
    for (final count in counts) {
      for (final up in [true, false]) {
        testWidgets('a whole round of $count simple pictures at $size, '
            'face ${up ? 'up' : 'down'}', (tester) async {
          final handle = tester.ensureSemantics();
          await const GentlePreferencesStore().save(
            GentlePreferences(pairs: count ~/ 2, keepVisible: up),
          );
          await _open(tester, MomentsThemeActivity.picturePairs, size: size);
          await tester.tap(find.byKey(const ValueKey('simple-garden')));
          await tester.pumpAndSettle();
          // A face-down board turns over by itself after the first look.
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
          final tiles = find.byType(MomentsPictureTile);
          expect(tiles, findsNWidgets(count));
          final names = [
            for (final e in tiles.evaluate())
              (e.widget as MomentsPictureTile).label,
          ];
          expect(names.toSet(), hasLength(count ~/ 2));
          final before = tester.getRect(tiles.last);
          for (final name in names.toSet()) {
            await tester.tap(tiles.at(names.indexOf(name)));
            await tester.pumpAndSettle();
            await tester.tap(tiles.at(names.lastIndexOf(name)));
            await tester.pumpAndSettle();
          }
          expect(find.text('All pairs together.'), findsOneWidget);
          expect(find.text('Continue').hitTestable(), findsOneWidget);
          expect(tester.getRect(tiles.last), before);
          expect(tester.takeException(), isNull);
          handle.dispose();
        }, skip: !gmRedesign);
      }
    }
  }

  testWidgets('24 saved on an iPad opens 16 on a phone', (tester) async {
    await const GentlePreferencesStore().save(
      const GentlePreferences(pairs: 12),
    );
    await _open(tester, MomentsThemeActivity.picturePairs);
    await tester.tap(find.byKey(const ValueKey('simple-garden')));
    await tester.pumpAndSettle();
    expect(find.byType(MomentsPictureTile), findsNWidgets(16));
    expect((await const GentlePreferencesStore().load()).pairs, 12);
  }, skip: !gmRedesign);
}
