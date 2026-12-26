import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/models/gentle_board.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_home_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_pairs_end_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_picture_styles_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_play_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pictures_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/today_session_page.dart';
import 'package:golden_moments/l10n/fallback_localizations.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const MomentsThemeActivity _pairs = MomentsThemeActivity.picturePairs;
const MomentsThemeActivity _look = MomentsThemeActivity.lookTogether;

/// A screen and what its status bar and home indicator take.
typedef _Device = ({String name, Size size, double top, double bottom});

const List<_Device> _devices = [
  (name: 'iPhone SE', size: Size(375, 667), top: 20, bottom: 0),
  (name: 'iPhone', size: Size(402, 874), top: 62, bottom: 34),
  (name: 'iPad upright', size: Size(834, 1210), top: 24, bottom: 20),
  (name: 'iPad on its side', size: Size(1210, 834), top: 24, bottom: 20),
];

final _Device _phone = _devices[1];

const MomentsPictureStyles _onlyOldDays = MomentsPictureStyles(
  off: {
    MomentsPictureStyle.photo,
    MomentsPictureStyle.simple,
    MomentsPictureStyle.painted,
  },
);

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  _Device? device,
  double scale = 1,
  String language = 'en',
  bool settle = true,
}) async {
  final (:size, :top, :bottom, name: _) = device ?? _phone;
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = FakeViewPadding(top: top, bottom: bottom)
    ..viewPadding = FakeViewPadding(top: top, bottom: bottom);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      locale: Locale(language),
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...fallbackLocalizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
  settle ? await tester.pumpAndSettle() : await tester.pump();
}

/// No family photos: files are not read in these tests.
Future<Directory> _noPhotos() async =>
    Directory('${Directory.systemTemp.path}/golden-moments-none');

Widget _chooser(MomentsThemeActivity activity) => MomentsThemePickerPage(
  activity: activity,
  photoDirectory: _noPhotos,
  clock: () => DateTime(2026, 12, 25),
);

void _save({
  MomentsPictureStyles? styles,
  MomentsLastGame? last,
  List<String>? interests,
  Set<String> hidden = const {},
}) => SharedPreferences.setMockInitialValues({
  'moments_first_run_done_v1': true,
  if (styles != null)
    PictureStylesStore.storageKey: jsonEncode(styles.toJson()),
  if (last != null) LastGameStore.storageKey: jsonEncode(last.toJson()),
  'moments_interests_v1': ?interests,
  if (hidden.isNotEmpty)
    ScenePreferences.storageKey: jsonEncode({
      'v': 1,
      'favorites': <String>[],
      'hidden': [...hidden],
    }),
});

/// Looking for family photos takes real time: waits until [finder] is there.
Future<void> _until(WidgetTester tester, Finder finder) async {
  await tester.runAsync(() async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 20));
    }
  });
  await tester.pumpAndSettle();
}

/// Home, with its picture decoded: real time has to pass for that.
Future<void> _pumpHome(WidgetTester tester) async {
  await tester.runAsync(() async {
    await _pump(tester, const GentleHomePage(), settle: false);
  });
  await _until(tester, find.text('For carers'));
}

List<Rect> _rects(WidgetTester tester, Finder finder) => [
  for (final e in finder.evaluate())
    tester.getRect(find.byElementPredicate((o) => o == e)),
];

final Finder _cards = find.byType(MomentsThemeCard);
final Finder _again = find.byKey(const ValueKey('play-again'));
Finder _segment(int index) => find.byKey(ValueKey('segment-$index'));
final Finder _more = find.byKey(const ValueKey('more-themes'));

double _scrolls(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .maxScrollExtent;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Puts every pair on the board together and goes on to the end.
Future<void> _finishBoard(WidgetTester tester) async {
  final tiles = find.byType(MomentsPictureTile);
  final labels = [
    for (final tile in tester.widgetList<MomentsPictureTile>(tiles)) tile.label,
  ];
  for (final label in labels.toSet()) {
    await tester.tap(tiles.at(labels.indexOf(label)));
    await tester.pumpAndSettle();
    await tester.tap(tiles.at(labels.lastIndexOf(label)));
    await tester.pumpAndSettle();
  }
  await _tap(tester, find.text('Continue'));
}

/// The three rounds: two boards with a picture after each, then one picture
/// more, up to the end.
Future<void> _finishGame(WidgetTester tester) async {
  for (var round = 1; round <= 2; round++) {
    expect(find.bySemanticsLabel('Round $round of 3'), findsOneWidget);
    await _finishBoard(tester);
    await _tap(tester, find.text('Next round'));
  }
  expect(find.text('Round 3 of 3'), findsOneWidget);
  await _tap(tester, find.text('Done'));
}

List<String> _assets(WidgetTester tester) => [
  for (final tile in tester.widgetList<MomentsPictureTile>(
    find.byType(MomentsPictureTile),
  ))
    (tile.image! as AssetImage).assetName,
];

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() {
    _save();
    MomentsFirstRunStore.lastKnownInterests = const [];
    PictureStylesStore.lastKnown = const MomentsPictureStyles();
  });

  group('the layout', () {
    for (final device in _devices) {
      for (final language in ['en', 'de', 'vi']) {
        testWidgets('${device.name}, $language: nothing to scroll at the '
            'usual size, no break at 130% and 200%', (tester) async {
          _save(
            last: const MomentsLastGame.theme(
              'travel',
              MomentsPictureStyle.photo,
            ),
          );
          for (final activity in [_pairs, _look]) {
            for (final scale in [1.0, 1.3, 2.0]) {
              await _pump(
                tester,
                _chooser(activity),
                device: device,
                scale: scale,
                language: language,
              );
              final why = '${activity.name} at $scale';
              expect(tester.takeException(), isNull, reason: why);
              expect(_cards, findsNWidgets(4), reason: why);
              expect(
                find.byType(MomentsTodayTile),
                findsOneWidget,
                reason: why,
              );
              // German names are long: on the smallest phone a little is left
              // to scroll.
              if (scale == 1) {
                expect(
                  _scrolls(tester),
                  device.name == 'iPhone SE' && language == 'de'
                      ? lessThan(130)
                      : 0,
                  reason: why,
                );
              }
              final cards = _rects(tester, _cards);
              for (final card in cards) {
                expect(card.width, greaterThanOrEqualTo(gmMTileMin));
                expect(card.height, greaterThanOrEqualTo(gmMTileMin));
                expect(card.size, cards.first.size, reason: why);
              }
              expect(
                tester.getSize(_more).height,
                greaterThanOrEqualTo(gmTargetPrimary),
              );
              expectNoAllCapsText(tester);
            }
          }
        });
      }

      testWidgets('${device.name}: nothing moves when the themes change or '
          'Play again appears', (tester) async {
        await _pump(tester, _chooser(_pairs), device: device);
        expect(_again, findsNothing);
        final cards = _rects(tester, _cards);

        _save(
          last: const MomentsLastGame.theme(
            'animals',
            MomentsPictureStyle.photo,
          ),
        );
        await _pump(tester, _chooser(_pairs), device: device);
        final again = tester.getRect(_again);
        final more = tester.getRect(_more);
        expect(_rects(tester, _cards), cards);
        // Play again comes first: above, or on the near side.
        expect(
          device.name == 'iPad on its side'
              ? again.right < more.left
              : again.bottom < more.top,
          isTrue,
        );

        // The last ones: fewer cards, everything else in its place.
        await _tap(tester, _segment(2));
        await _tap(tester, _more);
        await _tap(tester, _more);
        expect(find.text('First themes'), findsOneWidget);
        expect(_rects(tester, _cards), cards.take(1));
        expect(tester.getRect(_more), more);
        expect(tester.getRect(_again), again);

        // Another style: its themes from the first, in the same places.
        final row = _rects(tester, find.byType(MomentsSegmentRow));
        for (final (index, shown) in [(0, 4), (1, 4), (3, 4), (2, 4)]) {
          await _tap(tester, _segment(index));
          expect(_rects(tester, _cards), cards.take(shown));
          expect(tester.getRect(_again), again);
          expect(_rects(tester, find.byType(MomentsSegmentRow)), row);
          if (index == 3) {
            expect(_more, findsNothing);
          } else {
            expect(tester.getRect(_more), more);
          }
        }
        expect(find.text('Work and trades'), findsNothing);
      });
    }
  });

  group('what is offered', () {
    testWidgets('with Photo-style only, the themes that have some', (
      tester,
    ) async {
      _save(
        styles: const MomentsPictureStyles(
          off: {
            MomentsPictureStyle.simple,
            MomentsPictureStyle.painted,
            MomentsPictureStyle.oldDays,
          },
        ),
      );
      await _pump(tester, _chooser(_pairs));
      expect(find.byType(MomentsSegmentRow), findsNothing);
      final names = <String>[];
      for (var i = 0; i < 2; i++) {
        names.addAll([
          for (final c in tester.widgetList<MomentsThemeCard>(_cards)) c.label,
        ]);
        await _tap(tester, _more);
      }
      expect(names, [
        'Animals',
        'Cars and travel',
        'Food',
        'Flowers',
        'Places',
      ]);
    });

    testWidgets('the painted scenes are one card, favorites and all, and '
        'only while Painted is on', (tester) async {
      await _pump(tester, _chooser(_look));
      await _tap(tester, _more);
      await _tap(tester, _more);
      await _tap(tester, find.text('Painted scenes'));
      expect(
        find.byKey(const ValueKey('scene-garden-pond'), skipOffstage: false),
        findsOneWidget,
      );

      _save(
        styles: const MomentsPictureStyles(off: {MomentsPictureStyle.painted}),
      );
      await _pump(tester, _chooser(_look));
      await _tap(tester, _more);
      await _tap(tester, _more);
      expect(find.text('First themes'), findsOneWidget);
      expect(find.text('Painted scenes'), findsNothing);
    });

    testWidgets('the row has the styles that are on; a tap shows the themes '
        'of one, keeps it first and is read out', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, _chooser(_pairs));
      List<String> names() => [
        for (final c in tester.widgetList<MomentsThemeCard>(_cards)) c.label,
      ];
      void chosen(int index) {
        for (final (i, label) in [
          'Photo',
          'Simple',
          'Painted',
          'Old days',
        ].indexed) {
          expect(
            tester.getSemantics(find.text(label)),
            isSemantics(
              label: label,
              isButton: true,
              hasSelectedState: true,
              isSelected: i == index,
              isInMutuallyExclusiveGroup: true,
              hasTapAction: true,
            ),
          );
        }
      }

      chosen(0);
      expect(names().first, 'Animals');
      await _tap(tester, _segment(3));
      chosen(3);
      expect(names(), ['Home', 'Cars and travel', 'Streets', 'Music']);
      expect(_more, findsNothing);
      final saved = await const PictureStylesStore().load();
      expect(saved.enabled.first, MomentsPictureStyle.oldDays);
      expect(saved.startPlaysTheme, isTrue);

      // Only the painted themes have the scenes one by one among them.
      for (final (index, there) in [(0, false), (1, false), (2, true)]) {
        await _tap(tester, _segment(index));
        final all = names();
        while (find.text('First themes').evaluate().isEmpty) {
          await _tap(tester, _more);
          all.addAll(names());
        }
        expect(all.contains('Painted scenes'), there, reason: '$index');
      }
      semantics.dispose();
    });

    testWidgets('a short phone has no heading to see, but one to hear', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, _chooser(_pairs), device: _devices.first);
      expect(find.text('Choose a theme'), findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Choose a theme')),
        isSemantics(label: 'Choose a theme', isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('large text puts the styles two by two', (tester) async {
      await _pump(tester, _chooser(_pairs), scale: 1.3);
      expect(
        tester.getRect(_segment(2)).top,
        tester.getRect(_segment(0)).bottom,
      );
      for (var i = 0; i < 4; i++) {
        expect(
          tester.getSize(_segment(i)).height,
          greaterThanOrEqualTo(gmTargetPrimary),
        );
      }
    });

    testWidgets('The old days is one card of Look together, its four themes '
        'when it is the only style', (tester) async {
      List<String> names() => [
        for (final c in tester.widgetList<MomentsThemeCard>(_cards)) c.label,
      ];
      await _pump(tester, _chooser(_look));
      expect(find.byType(MomentsSegmentRow), findsNothing);
      await _tap(tester, _more);
      await _tap(tester, _more);
      expect(names(), contains('The old days'));
      await _tap(tester, find.text('The old days'));
      expect(find.text('The old days · 1 of 12'), findsOneWidget);

      _save(
        styles: const MomentsPictureStyles().withFirst({
          MomentsPictureStyle.oldDays,
        }),
      );
      await _pump(tester, _chooser(_look));
      expect(names().first, 'The old days');

      _save(styles: _onlyOldDays);
      await _pump(tester, _chooser(_look));
      expect(names(), ['Home', 'Cars and travel', 'Streets', 'Music']);
      await _tap(tester, find.text('Streets'));
      expect(find.text('Streets · 1 of 8'), findsOneWidget);
    });

    testWidgets("Today's pictures are single ones while Painted is off", (
      tester,
    ) async {
      _save(
        styles: const MomentsPictureStyles(off: {MomentsPictureStyle.painted}),
      );
      await _pump(tester, _chooser(_look));
      final tile = tester.widget<MomentsTodayTile>(
        find.byType(MomentsTodayTile),
      );
      expect((tile.image as AssetImage).assetName, isNot(contains('scenes/')));
      await _tap(tester, find.byType(MomentsTodayTile));
      expect(find.text('Today’s pictures · 1 of 3'), findsOneWidget);
    });
  });

  group('Play again', () {
    Future<void> shows(
      WidgetTester tester,
      String? detail, {
      String? cover,
    }) async {
      await _pump(tester, _chooser(_pairs));
      if (detail == null) {
        expect(_again, findsNothing);
        return;
      }
      final tile = tester.widget<MomentsTodayTile>(_again);
      expect(tile.detail, detail);
      if (cover != null) {
        expect((tile.image as AssetImage).assetName, contains(cover));
      }
    }

    testWidgets('names the last theme, in its style', (tester) async {
      _save(
        last: const MomentsLastGame.theme(
          'animals',
          MomentsPictureStyle.simple,
        ),
      );
      await shows(tester, 'Animals', cover: 'images/pictures/');
    });

    testWidgets('goes to the next style when that one was turned off', (
      tester,
    ) async {
      _save(
        last: const MomentsLastGame.theme('animals', MomentsPictureStyle.photo),
        styles: const MomentsPictureStyles(off: {MomentsPictureStyle.photo}),
      );
      await shows(tester, 'Animals', cover: 'images/pictures/');
    });

    testWidgets('is not there when the theme has nothing left, is unknown, '
        'or the photos are gone', (tester) async {
      _save(
        last: const MomentsLastGame.theme('music', MomentsPictureStyle.simple),
        styles: const MomentsPictureStyles(
          off: {MomentsPictureStyle.simple, MomentsPictureStyle.painted},
        ),
      );
      await shows(tester, null);
      _save(
        last: const MomentsLastGame.theme('gone', MomentsPictureStyle.simple),
      );
      await shows(tester, null);
      _save(last: const MomentsLastGame.familyPhotos());
      await shows(tester, null);
    });
  });

  group('Which pictures?', () {
    testWidgets('lists the styles that are on, the current one marked', (
      tester,
    ) async {
      MomentsPictureStyle? chosen;
      final pictures = const MomentsAvailablePictures(
        MomentsPictureStyles(off: {MomentsPictureStyle.painted}),
        momentsScenes,
      ).themes().first;
      for (final device in _devices) {
        for (final scale in [1.0, 2.0]) {
          await _pump(
            tester,
            Builder(
              builder: (context) => TextButton(
                onPressed: () async =>
                    chosen = await Navigator.of(context).push(
                      MaterialPageRoute<MomentsPictureStyle>(
                        builder: (_) => MomentsWhichPicturesPage(
                          pictures: pictures,
                          justPlayed: MomentsPictureStyle.photo,
                        ),
                      ),
                    ),
                child: const Text('open'),
              ),
            ),
            device: device,
            scale: scale,
          );
          await _tap(tester, find.text('open'));
          expect(tester.takeException(), isNull);
          expect(find.byType(MomentsPhotosTile), findsNWidgets(2));
          expect(find.text('Painted'), findsNothing);
          expect(
            tester
                .widget<MomentsPhotosTile>(
                  find.byKey(const ValueKey('style-photo')),
                )
                .detail,
            'Just played',
          );
          await _tap(tester, find.text('Simple'));
          expect(chosen, MomentsPictureStyle.simple);
        }
      }
    });
  });

  group('the end of a round', () {
    for (final device in _devices) {
      for (final language in ['en', 'de', 'vi']) {
        testWidgets('${device.name}, $language: holds at every text size', (
          tester,
        ) async {
          for (final scale in [1.0, 1.3, 2.0]) {
            for (final pictures in [true, false]) {
              await _pump(
                tester,
                Theme(
                  data: gmBuildMomentsTheme(
                    highContrast: false,
                    area: GmMomentsArea.player,
                  ),
                  child: MomentsPairsEndView(
                    picture: const AssetImage(
                      'assets/images/photo_style/car-red-small.webp',
                    ),
                    spoken: 'Red car',
                    themeName: 'travel',
                    idea: 'Ask: “What do you like about this picture?”',
                    onPlayAgain: () {},
                    onThemes: () {},
                    onPictures: pictures ? () {} : null,
                    onGoHome: () {},
                  ),
                ),
                device: device,
                scale: scale,
                language: language,
              );
              expect(tester.takeException(), isNull, reason: '$scale');
              expect(
                tester
                    .widget<MomentsButtonRow>(find.byType(MomentsButtonRow))
                    .buttons,
                hasLength(pictures ? 2 : 1),
              );
              expect(find.byType(MomentsPrimaryButton), findsOneWidget);
            }
          }
        });
      }
    }
  });

  group('Look together of a theme', () {
    testWidgets('mixes nothing in from a style that is off, at most twelve, '
        'and ends with ways on', (tester) async {
      _save(
        styles: const MomentsPictureStyles(
          off: {MomentsPictureStyle.painted, MomentsPictureStyle.photo},
        ),
      );
      await _pump(tester, _chooser(_look));
      await _tap(tester, find.text('Animals'));
      expect(find.byType(MomentsThemePicturesPage), findsOneWidget);
      for (var i = 1; i <= 12; i++) {
        expect(find.text('Animals · $i of 12'), findsOneWidget);
        final area = tester.widget<MomentsPhotoArea>(
          find.byType(MomentsPhotoArea),
        );
        expect(
          (area.photo as AssetImage).assetName,
          isNot(anyOf(contains('photo_style/'), contains('scenes/'))),
        );
        await _tap(tester, find.text(i == 12 ? 'Finish' : 'Next'));
      }
      expect(find.text('That’s all the animal pictures.'), findsOneWidget);
      await _tap(tester, find.text('Themes'));
      expect(find.text('Choose pictures'), findsOneWidget);
    });

    testWidgets('holds on every screen', (tester) async {
      final themes = const MomentsAvailablePictures(
        MomentsPictureStyles(),
        momentsScenes,
      ).themes();
      for (final device in _devices) {
        for (final scale in [1.0, 1.3, 2.0]) {
          await _pump(
            tester,
            MomentsThemePicturesPage(pictures: themes.first),
            device: device,
            scale: scale,
            language: 'de',
          );
          expect(tester.takeException(), isNull);
        }
      }
    });
  });

  group('the Picture styles page', () {
    Finder key(String id) => find.byKey(ValueKey(id));
    MomentsCarerSwitchRow row(WidgetTester tester, String id) =>
        tester.widget<MomentsCarerSwitchRow>(key(id));

    testWidgets('one style always stays on, and Show first lists the ones '
        'that are', (tester) async {
      await _pump(
        tester,
        const MomentsPictureStylesPage(photoDirectory: _noPhotos),
      );
      expect(find.text('One style always stays on.'), findsOneWidget);
      // The whole row is the target.
      await _tap(tester, find.text('More detail to look at.'));
      expect(row(tester, 'style-painted').value, isFalse);
      expect(key('first-painted'), findsNothing);
      await _tap(tester, key('first-simple'));
      expect(PictureStylesStore.lastKnown.enabled, [
        MomentsPictureStyle.simple,
        MomentsPictureStyle.photo,
        MomentsPictureStyle.oldDays,
      ]);
      await _tap(tester, key('places-asia'));
      expect(PictureStylesStore.lastKnown.places, MomentsOldDaysPlaces.asia);
      expect(
        tester.widget<MomentsCarerRow>(key('places-asia')).selected,
        isTrue,
      );
      await _tap(tester, key('style-oldDays'));
      expect(key('places-asia'), findsNothing);
      await _tap(tester, key('style-photo'));
      expect(row(tester, 'style-simple').onChanged, isNull);
      expect(row(tester, 'style-simple').value, isTrue);
      await _tap(tester, key('style-simple'));
      expect((await const PictureStylesStore().load()).enabled, [
        MomentsPictureStyle.simple,
      ]);
      await _tap(tester, key('family'));
      expect((await const PictureStylesStore().load()).familyPhotos, isFalse);
    });

    for (final device in _devices) {
      testWidgets('holds on ${device.name}', (tester) async {
        for (final language in ['en', 'de', 'vi']) {
          for (final scale in [1.0, 1.3, 2.0]) {
            await _pump(
              tester,
              const MomentsPictureStylesPage(photoDirectory: _noPhotos),
              device: device,
              scale: scale,
              language: language,
            );
            expect(tester.takeException(), isNull);
            expectNoAllCapsText(tester);
          }
        }
      });
    }
  });

  // The Moments board and Home need --dart-define=GM_REDESIGN=true.
  group('the room beside the words of the style row', () {
    for (final device in _devices.take(2)) {
      for (final language in ['en', 'vi', 'de']) {
        testWidgets('${device.name}, $language', (tester) async {
          List<Rect>? cells;
          for (var chosen = 0; chosen < 4; chosen++) {
            await _pump(
              tester,
              _chooser(_pairs),
              device: device,
              language: language,
            );
            await _tap(tester, _segment(chosen));
            final now = [
              for (var i = 0; i < 4; i++) tester.getRect(_segment(i)),
            ];
            expect(now, cells ?? now, reason: 'nothing moves');
            cells = now;
          }
          expect(cells!.map((r) => r.top).toSet(), hasLength(1));
          final rooms = [
            for (final (i, cell) in cells.indexed)
              // The pill is drawn 2 inside its cell.
              (cell.width -
                      4 -
                      tester
                          .renderObject<RenderParagraph>(
                            find.descendant(
                              of: _segment(i),
                              matching: find.byType(RichText),
                            ),
                          )
                          .getMaxIntrinsicWidth(double.infinity)) /
                  2,
          ];
          if (rooms.any((r) => r < 12)) {
            for (final room in rooms) {
              expect(room, closeTo(rooms.first, 0.6));
            }
          }
        });
      }
    }
  });

  group('playing', () {
    setUp(() => const GentlePreferencesStore().save(const GentlePreferences()));

    testWidgets('a theme starts at once; its end has Play again, Themes and '
        'Pictures; the last game is two taps from Home', (tester) async {
      await _pumpHome(tester);
      await tester.tap(find.text('Picture pairs'));
      await tester.pump();
      await _until(tester, find.text('Food'));
      await _tap(tester, find.text('Food'));
      expect(_assets(tester), everyElement(contains('photo_style/')));
      await _finishGame(tester);
      expect(
        find.text('The food pictures are together again.'),
        findsOneWidget,
      );
      await _tap(tester, find.text('Pictures'));
      expect(find.text('Which pictures?'), findsOneWidget);
      await _tap(tester, find.text('Simple'));
      expect(_assets(tester), everyElement(isNot(contains('photo_style/'))));
      await _finishGame(tester);
      // This game only: the carer's first style is as it was.
      expect(
        (await const PictureStylesStore().load()).enabled.first,
        MomentsPictureStyle.photo,
      );
      await _tap(tester, find.text('Home'));

      await tester.tap(find.text('Picture pairs'));
      await tester.pump();
      await _until(tester, _again);
      await tester.tap(_again);
      await tester.pumpAndSettle();
      expect(_assets(tester), everyElement(isNot(contains('photo_style/'))));
    });

    testWidgets('The old days: a round of one region, Play again of the '
        'other, Themes back to its themes, and Start follows', (tester) async {
      _save();
      await const GentlePreferencesStore().save(const GentlePreferences());
      await _pumpHome(tester);
      await tester.tap(find.text('Picture pairs'));
      await tester.pump();
      await _until(tester, _segment(3));
      await _tap(tester, _segment(3));
      await _tap(tester, find.text('Streets'));
      expect(_assets(tester), everyElement(contains('/old-streets-eu-')));
      await _finishGame(tester);
      expect(
        find.text('The street pictures are together again.'),
        findsOneWidget,
      );
      expect(find.text('Pictures'), findsNothing);
      await _tap(tester, find.text('Play again'));
      expect(_assets(tester), everyElement(contains('/old-streets-asia-')));
      await _finishGame(tester);
      await tester.tap(find.text('Themes'));
      await tester.pump();
      await _until(tester, _again);
      expect(tester.widget<MomentsTodayTile>(_again).detail, 'Streets');

      // Another style above leaves Play again as it was.
      await _tap(tester, _segment(1));
      expect(tester.widget<MomentsTodayTile>(_again).detail, 'Streets');
      await tester.tap(_again);
      await tester.pumpAndSettle();
      expect(_assets(tester), everyElement(contains('/old-streets-eu-')));
      await _finishGame(tester);
      await tester.tap(find.text('Themes'));
      await tester.pump();
      await _until(tester, _segment(3));
      await _tap(tester, _segment(3));
      await _tap(tester, find.byType(MomentsExitButton));
      await _until(tester, find.text('Start'));
      await _tap(tester, find.text('Start'));
      expect(_assets(tester), everyElement(contains('/old-')));
    });

    testWidgets('an unfinished board of The old days comes back in its region, '
        'unless that is not shown any more', (tester) async {
      for (final places in MomentsOldDaysPlaces.values) {
        _save(
          styles: _onlyOldDays.withPlaces(places),
          interests: const ['music'],
        );
        await const GentleSessionStore().save(
          'old-days-music',
          GentleSession.fromBoard(
            GentleBoard(['old-music-asia-drum', 'old-music-asia-zither']),
          ),
        );
        await const OldDaysRegionStore().save(MomentsOldDaysRegion.asia);
        await _pump(tester, _chooser(_pairs));
        await _tap(tester, find.text('Music'));
        final offered = places != MomentsOldDaysPlaces.europe;
        // Without a question, as in a painted scene.
        expect(find.text('Carry on'), findsNothing);
        expect(
          _assets(tester).toSet(),
          offered
              ? {
                  for (final id in ['drum', 'zither'])
                    'assets/images/old_days/old-music-asia-$id.webp',
                }
              : everyElement(contains('-eu-')),
          reason: places.name,
        );
      }
    });

    testWidgets('with one style the end has no Pictures', (tester) async {
      _save(
        styles: const MomentsPictureStyles(
          off: {
            MomentsPictureStyle.photo,
            MomentsPictureStyle.painted,
            MomentsPictureStyle.oldDays,
          },
        ),
      );
      await const GentlePreferencesStore().save(const GentlePreferences());
      await _pump(tester, _chooser(_pairs));
      await _tap(tester, find.text('Animals'));
      await _finishGame(tester);
      expect(find.text('Pictures'), findsNothing);
      await _tap(tester, find.text('Themes'));
      expect(tester.widget<MomentsTodayTile>(_again).detail, 'Animals');
    });

    testWidgets('Painted opens a scene of the theme that is not hidden, and '
        'another one the next time', (tester) async {
      final ids = [
        for (final s in momentsScenes)
          if (s.themeId == 'animals') s.id,
      ];
      _save(
        styles: const MomentsPictureStyles(
          order: [
            MomentsPictureStyle.painted,
            MomentsPictureStyle.photo,
            MomentsPictureStyle.simple,
            MomentsPictureStyle.oldDays,
          ],
        ),
        last: MomentsLastGame.theme(
          'animals',
          MomentsPictureStyle.painted,
          sceneId: ids[0],
        ),
        hidden: {...ids.skip(3)},
      );
      final seen = <String>{};
      for (var i = 0; i < 6; i++) {
        await _pump(tester, _chooser(_pairs));
        await tester.tap(find.byKey(const ValueKey('theme-animals')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        seen.add(
          tester
              .widget<MomentsScenePlayPage>(find.byType(MomentsScenePlayPage))
              .scene
              .id,
        );
      }
      expect(seen, {ids[1], ids[2]});
    });

    testWidgets('Start plays a theme while Painted is off, and an unfinished '
        'painted session waits', (tester) async {
      _save(
        styles: const MomentsPictureStyles(off: {MomentsPictureStyle.painted}),
        interests: ['music'],
      );
      await const TodayProgressStore().save(
        const TodayProgress(TodayStep.round2, sceneId: 'garden-pond', seed: 4),
      );
      await _pumpHome(tester);
      expect(find.text('Continue'), findsNothing);
      await _tap(tester, find.text('Start'));
      final game = tester.widget<MomentsThemeGamePage>(
        find.byType(MomentsThemeGamePage),
      );
      expect(game.pictures.theme.id, 'music');
      expect(_assets(tester), everyElement(isNot(contains('photo_style/'))));
      expect((await const TodayProgressStore().load())!.sceneId, 'garden-pond');
      await _finishGame(tester);
      await _tap(tester, find.text('Themes'));
      await _until(tester, find.text('Choose a theme'));
      expect(find.text('Choose a theme'), findsOneWidget);
      await _tap(tester, find.text('Home'));
      expect(find.text('Start'), findsOneWidget);
    });

    for (final style in [
      MomentsPictureStyle.photo,
      MomentsPictureStyle.simple,
    ]) {
      testWidgets('Start plays a theme in ${style.name} once that was chosen, '
          'also when what they enjoy has none', (tester) async {
        // Music has no photo-style pictures.
        _save(
          styles: const MomentsPictureStyles().withFirst({style}),
          interests: ['music'],
        );
        await _pumpHome(tester);
        await _tap(tester, find.text('Start'));
        final game = tester.widget<MomentsThemeGamePage>(
          find.byType(MomentsThemeGamePage),
        );
        expect(
          game.pictures.theme.id == 'music',
          style == MomentsPictureStyle.simple,
        );
        expect(
          _assets(tester),
          everyElement(
            style == MomentsPictureStyle.photo
                ? contains('photo_style/')
                : isNot(contains('photo_style/')),
          ),
        );
      });
    }

    testWidgets('Start follows Show first when it is changed later', (
      tester,
    ) async {
      Future<void> showFirst(MomentsPictureStyle style) async {
        await _pump(
          tester,
          const MomentsPictureStylesPage(photoDirectory: _noPhotos),
        );
        await _tap(tester, find.byKey(ValueKey('first-${style.name}')));
        await _pumpHome(tester);
        await tester.tap(find.text('Start'));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await _pumpHome(tester);
      await tester.tap(find.text('Start'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(TodaySessionPage), findsOneWidget);
      // Finished, so that Home has Start again and not Continue.
      await tester.pumpWidget(const SizedBox());
      await TodaySessionPage.reset();
      // It is marked already, and a tap on it says so.
      await showFirst(MomentsPictureStyle.photo);
      expect(find.byType(MomentsThemeGamePage), findsOneWidget);
      await showFirst(MomentsPictureStyle.painted);
      expect(find.byType(TodaySessionPage), findsOneWidget);
    });

    testWidgets('an unfinished painted session keeps Continue and Restart '
        'when another style is chosen', (tester) async {
      for (final button in ['Continue', 'Restart']) {
        _save(
          styles: const MomentsPictureStyles().withFirst({
            MomentsPictureStyle.simple,
          }),
        );
        await const TodayProgressStore().save(
          const TodayProgress(
            TodayStep.round2,
            sceneId: 'garden-pond',
            seed: 4,
          ),
        );
        await _pumpHome(tester);
        expect(find.text('Start'), findsNothing);
        await tester.tap(find.text(button));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final page = tester.widget<TodaySessionPage>(
          find.byType(TodaySessionPage),
        );
        expect(
          button == 'Continue' ? page.resume?.sceneId : page.scene?.id,
          'garden-pond',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('an unfinished board of an earlier version comes back, with '
        'pictures that are in another theme now', (tester) async {
      SharedPreferences.setMockInitialValues({
        'moments_first_run_done_v1': true,
      });
      await const GentleSessionStore().save(
        'simple-garden',
        GentleSession.fromBoard(GentleBoard(['sunflower', 'pumpkin'])),
      );
      await const PictureStylesStore().change(
        (now) => now.withFirst({MomentsPictureStyle.simple}),
      );
      await _pump(tester, _chooser(_pairs));
      await _tap(tester, _more);
      await _tap(tester, find.text('Flowers'));
      expect(
        {for (final a in _assets(tester)) a.split('/').last.split('.').first},
        {'sunflower', 'pumpkin'},
      );
    });
  }, skip: !gmRedesign);
}
