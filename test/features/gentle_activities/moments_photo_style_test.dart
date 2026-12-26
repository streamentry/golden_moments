import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/board_pictures.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_photo_style.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/l10n/fallback_localizations.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

final List<ActivityPicture> _all = [
  for (final pictures in momentsPhotoStylePictures.values) ...pictures,
];

int _alike(Iterable<ActivityPicture> pictures) {
  final board = {for (final p in pictures) p.id};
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
  final none = Directory('${Directory.systemTemp.path}/no-photos-here');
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
        photoDirectory: () async => none,
        clock: () => DateTime(2026, 12, 25),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('84 pictures, each with its own id, name and file', () {
    expect(_all, hasLength(84));
    expect({for (final p in _all) p.id}, hasLength(84));
    expect({for (final p in _all) p.label}, hasLength(84));
    final others = {for (final p in ActivityPicture.samples) p.id};
    for (final p in _all) {
      expect(File(p.asset!).existsSync(), isTrue, reason: p.id);
      expect(others, isNot(contains(p.id)));
    }
    expect(
      Directory('assets/images/photo_style').listSync(),
      hasLength(84),
      reason: 'no file without a place in the app',
    );
  });

  test('every picture is recorded as generated, under its name', () {
    final register = jsonDecode(
      File('docs/photo-style-image-sources.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final images = (register['images'] as List).cast<Map<String, dynamic>>();
    expect(
      {for (final i in images) i['id']: (i['name'], i['asset'])},
      {for (final p in _all) p.id: (p.label, p.asset)},
    );
    expect(register['meaning'], contains('generated'));
  });

  test('names are translated in every app language, none twice', () async {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = await AppLocalizations.delegate.load(locale);
      final names = [for (final p in _all) p.localizedLabel(l10n)];
      expect(names.where((n) => n.trim().isEmpty), isEmpty);
      if (locale.languageCode == 'en') {
        expect(names, [for (final p in _all) p.label]);
      }
      if (const {'en', 'vi', 'de', 'fr', 'es'}.contains(locale.languageCode)) {
        expect(names.toSet(), hasLength(84), reason: '$locale');
      }
    }
  });

  group('the pictures of a board', () {
    for (final theme in momentsThemes) {
      final pictures = theme.photoStylePictures;
      if (pictures.isEmpty) continue;
      test('${theme.id}: no picture twice, and none that look alike', () {
        for (final tablet in [false, true]) {
          for (final wanted in momentsPairChoices(tablet: tablet)) {
            final pairs = momentsPairsFor(
              wanted,
              tablet: tablet,
              available: pictures.length,
            );
            expect(
              pairs,
              min(
                wanted,
                const {'garden', 'travel'}.contains(theme.id) ? 8 : 12,
              ),
            );
            for (var seed = 0; seed < 40; seed++) {
              final board = momentsDifferentPictures(
                [...pictures]..shuffle(Random(seed)),
                pairs,
              );
              expect({for (final p in board) p.id}, hasLength(pairs));
              expect(
                _alike(board),
                // Ten cars, three of them much like another: a board of
                // sixteen has to use one of those.
                theme.id == 'travel' && pairs == 8 ? 1 : 0,
                reason: '$pairs pairs, seed $seed',
              );
            }
          }
        }
      });
    }

    test('every look-alike is a picture there is', () {
      final ids = {for (final p in _all) p.id};
      final prefixes = {for (final id in ids) id.split('-').first};
      for (final group in momentsLookAlikes) {
        for (final id in group) {
          if (id.contains('-') &&
              prefixes.contains(id.split('-').first) &&
              group.any(ids.contains)) {
            expect(ids, contains(id));
          }
        }
      }
    });
  });

  testWidgets('Picture pairs offers them where a theme has some', (
    tester,
  ) async {
    for (final theme in momentsThemes) {
      expect(
        theme.photoStylePictures.isNotEmpty,
        const {
          'garden',
          'kitchen',
          'animals',
          'travel',
          'seaside',
        }.contains(theme.id),
        reason: theme.id,
      );
    }
    // Photo shows the themes that have some; the others are among Simple.
    await _open(tester, MomentsThemeActivity.picturePairs);
    String cover(String id) =>
        (tester
                    .widget<MomentsThemeCard>(find.byKey(ValueKey('theme-$id')))
                    .image!
                as AssetImage)
            .assetName;
    expect(cover('animals'), startsWith('assets/images/photo_style/'));
    expect(find.byKey(const ValueKey('theme-music')), findsNothing);
    await tester.tap(find.text('Simple'));
    await tester.pumpAndSettle();
    expect(cover('music'), isNot(contains('photo_style/')));
  });

  // The Moments board needs --dart-define=GM_REDESIGN=true.
  for (final (size, count) in const [
    (Size(390, 844), 4),
    (Size(390, 844), 16),
    (Size(834, 1210), 24),
  ]) {
    testWidgets('a whole game of $count at $size, one style only', (
      tester,
    ) async {
      await const GentlePreferencesStore().save(
        GentlePreferences(pairs: count ~/ 2),
      );
      await _open(tester, MomentsThemeActivity.picturePairs, size: size);
      final tile = find.byKey(const ValueKey('theme-animals'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      final tiles = find.byType(MomentsPictureTile);
      expect(tiles, findsNWidgets(count));
      final shown = <String>{};
      for (var round = 0; round < 2; round++) {
        expect(tiles, findsNWidgets(count));
        final images = [
          for (final e in tiles.evaluate())
            ((e.widget as MomentsPictureTile).image! as AssetImage).assetName,
        ];
        expect(images, everyElement(startsWith('assets/images/photo_style/')));
        for (final image in images.toSet()) {
          expect(shown.add(image), isTrue, reason: 'there are 24 animals');
          await tester.tap(tiles.at(images.indexOf(image)));
          await tester.pumpAndSettle();
          await tester.tap(tiles.at(images.lastIndexOf(image)));
          await tester.pumpAndSettle();
        }
        expect(find.text('All pairs together.'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next round'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(
        find.text('The animal pictures are together again.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }, skip: !gmRedesign);
  }
}
