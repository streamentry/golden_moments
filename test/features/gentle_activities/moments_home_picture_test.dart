import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_start_theme.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/models/gentle_board.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_home_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/today_session_page.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const MomentsPictureStyle _photo = MomentsPictureStyle.photo;
const MomentsPictureStyle _simple = MomentsPictureStyle.simple;
const MomentsPictureStyle _painted = MomentsPictureStyle.painted;
const MomentsPictureStyle _oldDays = MomentsPictureStyle.oldDays;

MomentsPictureStyles _first(MomentsPictureStyle style) =>
    const MomentsPictureStyles().withFirst({style});

void _save(
  MomentsPictureStyles styles, {
  List<String> interests = const [],
  MomentsLastGame? last,
}) {
  SharedPreferences.setMockInitialValues({
    'moments_first_run_done_v1': true,
    'moments_interests_v1': interests,
    PictureStylesStore.storageKey: jsonEncode(styles.toJson()),
    if (last != null) LastGameStore.storageKey: jsonEncode(last.toJson()),
  });
  MomentsFirstRunStore.lastKnownInterests = const [];
  PictureStylesStore.lastKnown = const MomentsPictureStyles();
}

/// Pictures decode and photos are looked for in real time.
Future<void> _until(WidgetTester tester, bool Function() ready) async {
  await tester.runAsync(() async {
    for (var i = 0; i < 200 && !ready(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 20));
    }
  });
  expect(ready(), isTrue);
}

Future<void> _pumpHome(WidgetTester tester) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(402, 874);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const GentleHomePage(),
    ),
  );
  await _until(tester, () => find.text('For carers').evaluate().isNotEmpty);
}

MomentsHomeView _view(WidgetTester tester) => tester.widget<MomentsHomeView>(
  find.byType(MomentsHomeView, skipOffstage: false),
);

String _behindHome(WidgetTester tester) =>
    (_view(tester).scene as AssetImage).assetName;

Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Opens what the button Start opens and gives the game of the theme.
Future<MomentsThemeGamePage> _start(WidgetTester tester) async {
  await tester.tap(find.text('Start'));
  await _wait(tester);
  return tester.widget<MomentsThemeGamePage>(find.byType(MomentsThemeGamePage));
}

List<String> _board(WidgetTester tester) => [
  for (final tile in tester.widgetList<MomentsPictureTile>(
    find.byType(MomentsPictureTile),
  ))
    (tile.image! as AssetImage).assetName,
];

/// The picture that belongs to what is on the board.
String _pictureFor(WidgetTester tester, MomentsThemeGamePage game) {
  final board = _board(tester);
  final style = board.first.contains('photo_style/')
      ? _photo
      : board.first.contains('old_days/')
      ? _oldDays
      : _simple;
  final region = style != _oldDays
      ? null
      : board.first.contains('-eu-')
      ? MomentsOldDaysRegion.europe
      : MomentsOldDaysRegion.asia;
  return momentsHomePicture(game.pictures.theme.id, style, region)!.assetName;
}

void main() {
  test('everything Start can open has a picture, and none is left over', () {
    final used = <String>{};
    // Each set of styles that can be on, in each order that puts one first.
    for (var on = 1; on < 16; on++) {
      for (final first in MomentsPictureStyle.values) {
        for (final places in MomentsOldDaysPlaces.values) {
          final styles = MomentsPictureStyles(
            off: {
              for (final style in MomentsPictureStyle.values)
                if (on & (1 << style.index) == 0) style,
            },
          ).withFirst({first}).withPlaces(places);
          if (!styles.startPlaysTheme) continue;
          final themes = MomentsAvailablePictures(
            styles,
            momentsScenes,
          ).startThemes();
          for (final pictures in themes) {
            final style = pictures.styles.first;
            for (final region
                in style == _oldDays
                    ? MomentsOldDaysRegion.values
                    : const <MomentsOldDaysRegion?>[null]) {
              final picture = momentsHomePicture(
                pictures.theme.id,
                style,
                region,
              );
              expect(picture, isNotNull, reason: '${pictures.theme.id} $style');
              used.add(picture!.assetName);
            }
          }
        }
      }
    }
    expect(used, {
      for (final file in Directory('assets/images/home').listSync()) file.path,
    });
    expect(used, hasLength(21));
  });

  test('every picture is recorded as generated', () {
    final register = jsonDecode(
      File('docs/home-image-sources.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final images = (register['images'] as List).cast<Map<String, dynamic>>();
    expect(images, hasLength(21));
    for (final image in images) {
      final bytes = File(image['asset'] as String).readAsBytesSync();
      expect(sha256.convert(bytes).toString(), image['sha256']);
      expect(bytes.length, image['bytes']);
      expect(image['prompt'], isNotEmpty);
    }
    expect(register['meaning'], contains('generated'));
  });

  group('the pick', () {
    Future<MomentsStartTheme> pick([MomentsStartTheme? now, int seed = 1]) =>
        MomentsStartTheme.pick(now: now, random: Random(seed));

    test('stays until it was played', () async {
      _save(_first(_simple));
      final now = await pick();
      for (var seed = 0; seed < 20; seed++) {
        final again = await pick(now, seed);
        expect(again.pictures.theme.id, now.pictures.theme.id);
      }
      await const LastGameStore().save(
        MomentsLastGame.theme(now.pictures.theme.id, _simple),
      );
      for (var seed = 0; seed < 20; seed++) {
        final next = await pick(now, seed);
        expect(next.pictures.theme.id, isNot(now.pictures.theme.id));
      }
    });

    test('follows the style, the places and the interests', () async {
      _save(_first(_photo));
      final photo = await pick();
      expect(photo.style, _photo);
      await const PictureStylesStore().change((_) => _first(_oldDays));
      expect(photo.fits(PictureStylesStore.lastKnown), isFalse);
      final old = await pick(photo);
      expect(old.style, _oldDays);
      for (final (places, region) in [
        (MomentsOldDaysPlaces.asia, MomentsOldDaysRegion.asia),
        (MomentsOldDaysPlaces.europe, MomentsOldDaysRegion.europe),
      ]) {
        await const PictureStylesStore().change((s) => s.withPlaces(places));
        expect((await pick(old)).region, region);
      }
      await const PictureStylesStore().change((_) => _first(_simple));
      final simple = await pick(old);
      await const MomentsFirstRunStore().saveInterests(['music']);
      expect((await pick(simple)).pictures.theme.id, 'music');
    });

    test('with a mix the region stays too, unless a board waits in the other '
        'one', () async {
      _save(_first(_oldDays));
      final now = await pick();
      expect(now.region, MomentsOldDaysRegion.europe);
      // Another theme was played in Europe: nothing changes here.
      await const OldDaysRegionStore().save(MomentsOldDaysRegion.europe);
      expect((await pick(now)).region, MomentsOldDaysRegion.europe);
      final theme = now.pictures.theme;
      final asia = theme.oldDaysPictures![MomentsOldDaysRegion.asia]!;
      await const GentleSessionStore().save(
        theme.id,
        GentleSession.fromBoard(GentleBoard([asia[0].id, asia[1].id])),
      );
      expect((await pick(now)).region, MomentsOldDaysRegion.asia);
      // Looking ahead is not a game.
      expect(
        await const OldDaysRegionStore().load(),
        MomentsOldDaysRegion.europe,
      );
    });
  });

  group('Home', () {
    if (!gmRedesign) return;
    setUpAll(loadMomentsFonts);

    for (final style in [_photo, _simple]) {
      for (final pictures in MomentsAvailablePictures(
        _first(style),
        momentsScenes,
      ).startThemes()) {
        final id = pictures.theme.id;
        testWidgets('shows $id in ${style.name} and Start opens it', (
          tester,
        ) async {
          _save(_first(style), interests: [id]);
          await _pumpHome(tester);
          expect(_behindHome(tester), endsWith('/${style.name}-$id.webp'));
          expect(_view(tester).pale, isTrue);
          final game = await _start(tester);
          expect(game.pictures.theme.id, id);
          expect(_pictureFor(tester, game), _behindHome(tester));
        });
      }
    }

    for (final places in MomentsOldDaysPlaces.values) {
      for (final last in MomentsOldDaysRegion.values) {
        testWidgets('shows The old days it opens: ${places.name} after '
            '${last.name}', (tester) async {
          final seen = <String>{};
          for (var i = 0; i < 6; i++) {
            _save(_first(_oldDays).withPlaces(places));
            await const OldDaysRegionStore().save(last);
            await _pumpHome(tester);
            final behind = _behindHome(tester);
            seen.add(behind);
            final game = await _start(tester);
            expect(_pictureFor(tester, game), behind);
          }
          expect(
            seen,
            everyElement(
              contains(
                places.after(last) == MomentsOldDaysRegion.asia
                    ? '-asia'
                    : '-eu',
              ),
            ),
          );
        });
      }
    }

    testWidgets('with Painted off a theme without photo-style pictures shows '
        'its simple picture', (tester) async {
      _save(const MomentsPictureStyles(off: {_painted}), interests: ['music']);
      await _pumpHome(tester);
      expect(_behindHome(tester), endsWith('/simple-music.webp'));
      final game = await _start(tester);
      expect(_pictureFor(tester, game), _behindHome(tester));
    });

    for (final (name, styles) in [
      ('nothing chosen', const MomentsPictureStyles()),
      ('Painted chosen', _first(_painted)),
    ]) {
      testWidgets('keeps the painted scene Start opens: $name', (tester) async {
        _save(styles);
        await _pumpHome(tester);
        final behind = _view(tester);
        expect(behind.pale, isFalse);
        await tester.tap(find.text('Start'));
        await _wait(tester);
        final page = tester.widget<TodaySessionPage>(
          find.byType(TodaySessionPage),
        );
        expect(behind.scene, page.scene!.corner1);
      });
    }

    testWidgets('keeps the scene of an unfinished painted session', (
      tester,
    ) async {
      _save(_first(_photo));
      await const TodayProgressStore().save(
        const TodayProgress(TodayStep.round2, sceneId: 'garden-pond', seed: 4),
      );
      await _pumpHome(tester);
      expect(find.text('Continue'), findsOneWidget);
      expect(_behindHome(tester), contains('garden-pond_corner1'));
      expect(_view(tester).pale, isFalse);
    });

    testWidgets('keeps its picture after a visit elsewhere, and changes it '
        'once with a style chosen among the themes', (tester) async {
      _save(_first(_photo));
      await _pumpHome(tester);
      final photo = _behindHome(tester);

      Future<void> visit({String? choose}) async {
        await _wait(tester);
        await tester.tap(find.text('Picture pairs'));
        await tester.pump();
        await _until(
          tester,
          () => find.byKey(const ValueKey('segment-0')).evaluate().isNotEmpty,
        );
        await _wait(tester);
        if (choose != null) {
          await tester.tap(find.byKey(ValueKey(choose)));
          await _wait(tester);
          // Not before they are back.
          expect(_behindHome(tester), photo);
        }
        await tester.tap(find.text('Home').first);
        await _wait(tester);
      }

      for (var i = 0; i < 3; i++) {
        await visit();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await _wait(tester);
        expect(_behindHome(tester), photo);
      }

      final button = tester.getRect(find.text('Start'));
      final chip = tester.getRect(find.text('For carers'));
      await visit(choose: 'segment-1');
      await _until(tester, () => _behindHome(tester).contains('/simple-'));
      await _wait(tester);
      expect(tester.getRect(find.text('Start')), button);
      expect(tester.getRect(find.text('For carers')), chip);
      final game = await _start(tester);
      expect(_pictureFor(tester, game), _behindHome(tester));
    });
  });

  group('another picture', () {
    const first = AssetImage('assets/images/home/photo-animals.webp');
    const second = AssetImage('assets/images/home/simple-travel.webp');

    Future<void> pump(
      WidgetTester tester,
      ImageProvider scene, {
      bool still = false,
    }) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            size: tester.view.physicalSize,
            disableAnimations: still,
          ),
          child: MomentsHomeView(
            scene: scene,
            pale: true,
            riseIn: true,
            onStart: () {},
            onPicturePairs: () {},
            onLookTogether: () {},
            onForCarers: () {},
          ),
        ),
      ),
    );

    Finder image(ImageProvider scene) =>
        find.byWidgetPredicate((w) => w is Image && w.image == scene);
    double opacity(WidgetTester tester, ImageProvider scene) => tester
        .widget<Opacity>(
          find.ancestor(of: image(scene), matching: find.byType(Opacity)).first,
        )
        .opacity;

    testWidgets('fades in once over the one before, also after a turn', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(820, 1180);
      addTearDown(tester.view.reset);
      await pump(tester, first);
      await _wait(tester);
      await pump(tester, second);
      expect(opacity(tester, second), 0);
      expect(image(first), findsOneWidget);
      expect(image(momentsHomeScene), findsNothing);
      await _wait(tester);
      expect(opacity(tester, second), 1);
      tester.view.physicalSize = const Size(1180, 820);
      await pump(tester, second);
      expect(tester.takeException(), isNull);
      expect(opacity(tester, second), 1);
    });

    testWidgets('is there at once with Reduce Motion', (tester) async {
      await pump(tester, first, still: true);
      await pump(tester, second, still: true);
      expect(opacity(tester, second), 1);
    });
  });
}
