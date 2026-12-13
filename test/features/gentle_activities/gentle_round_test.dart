import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The shipped Moments families, so layout is measured with real glyphs.
Future<void> _loadMomentsFonts() async {
  final atkinson = FontLoader(gmMFontFamily)
    ..addFont(
      rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
    );
  final charis = FontLoader(gmMDisplayFontFamily)
    ..addFont(rootBundle.load('assets/fonts/Charis-Bold.ttf'));
  await Future.wait([atkinson.load(), charis.load()]);
}

ActivityPicture _picture(String id) =>
    ActivityPicture.samples.firstWhere((p) => p.id == id);

final List<ActivityPicture> _round1 = [
  for (final id in const ['rose', 'watering-can', 'tulip', 'sunflower'])
    _picture(id),
];

Widget _app({
  String? roundLabel,
  VoidCallback? onRoundFinished,
  bool keepPictureOrder = false,
  String sessionKey = 'today-round-1',
  List<ActivityPicture>? pictures,
  int? breakRound,
  bool keepUntouchedBoard = false,
}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: gmRedesign
      ? gmBuildMomentsTheme(highContrast: false, area: GmMomentsArea.player)
      : gmBuildTheme(),
  home: GentleGamePage(
    pictures: pictures ?? _round1,
    sessionKey: sessionKey,
    roundLabel: roundLabel,
    onRoundFinished: onRoundFinished,
    keepPictureOrder: keepPictureOrder,
    breakRound: breakRound,
    keepUntouchedBoard: keepUntouchedBoard,
  ),
);

/// The pictures on the board, in their places.
List<String> _layout(WidgetTester tester) => [
  for (final tile in tester.widgetList<MomentsPictureTile>(
    find.byType(MomentsPictureTile),
  ))
    tile.label,
];

Finder _tilesNamed(String name) =>
    find.bySemanticsLabel(RegExp('^$name, tile \\d+\$'));

Future<void> _findPair(WidgetTester tester, String name) async {
  final tiles = _tilesNamed(name);
  expect(tiles, findsNWidgets(2), reason: name);
  await tester.tap(tiles.at(0));
  await tester.pump();
  await tester.tap(tiles.at(1));
  await tester.pump();
}

void main() {
  setUpAll(_loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('keepPictureOrder takes the first two pictures, not a draw', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    // Whatever the random draw, the board is always rose and watering can.
    for (var i = 0; i < 5; i++) {
      await tester.pumpWidget(_app(keepPictureOrder: true));
      await tester.pumpAndSettle();
      expect(_tilesNamed('Rose'), findsNWidgets(2));
      expect(_tilesNamed('Watering can'), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox());
    }
    handle.dispose();
  });

  testWidgets('a Today round comes back as it was, without asking again', (
    tester,
  ) async {
    // Continue on Home was the choice; the round must not ask a second time.
    await const GentleSessionStore().save(
      'today-round-1',
      const GentleSession(
        cards: ['rose', 'watering-can', 'watering-can', 'rose'],
        matched: [1, 2],
        selected: [],
      ),
    );
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(onRoundFinished: () {}, keepPictureOrder: true),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Pick up where you left off?'), findsNothing);
    // The watering cans are still found: the same board, not a new one.
    // (The Moments tile says it in its label, the default tile in its value.)
    final cans = find.bySemanticsLabel(RegExp('^Watering can'));
    expect(cans, findsNWidgets(2));
    for (final can in cans.evaluate()) {
      final node = tester.getSemantics(find.byWidget(can.widget));
      expect('${node.label} ${node.value}', contains('Matched'));
    }
    handle.dispose();
  });

  testWidgets('outside a Today round a saved board is still offered', (
    tester,
  ) async {
    await const GentleSessionStore().save(
      'today-round-1',
      const GentleSession(
        cards: ['rose', 'watering-can', 'watering-can', 'rose'],
        matched: [1, 2],
        selected: [],
      ),
    );
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Pick up where you left off?'), findsOneWidget);
  });

  testWidgets('without the new options the board is unchanged', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Round 1 of 3'), findsNothing);
    expect(find.text('Carry on'), findsNothing);
  });

  // The Moments view is chosen when the app is built with
  // --dart-define=GM_REDESIGN=true, so these run in that build.
  group('Today round (Moments)', () {
    testWidgets('shows the chip; Carry on only when complete, then calls', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      var finished = 0;
      await tester.pumpWidget(
        _app(
          roundLabel: 'Round 1 of 3',
          onRoundFinished: () => finished++,
          keepPictureOrder: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Round 1 of 3'), findsOneWidget);
      expect(find.text('Carry on'), findsNothing);

      await _findPair(tester, 'Rose');
      expect(find.text('Carry on'), findsNothing);
      await _findPair(tester, 'Watering can');
      await tester.pumpAndSettle();
      expect(find.text('Carry on'), findsOneWidget);
      expect(find.text('Play again'), findsNothing);
      expect(find.text('Done for now'), findsNothing);
      // Never advances by itself.
      expect(finished, 0);

      await tester.tap(find.text('Carry on'));
      await tester.pumpAndSettle();
      expect(finished, 1);
      handle.dispose();
    }, skip: !gmRedesign);

    testWidgets('Carry on clears the round saved board', (tester) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      const store = GentleSessionStore();
      await tester.pumpWidget(
        _app(
          roundLabel: 'Round 1 of 3',
          onRoundFinished: () {},
          keepPictureOrder: true,
        ),
      );
      await tester.pumpAndSettle();
      await _findPair(tester, 'Rose');
      await tester.pumpAndSettle();
      // A half-done board is kept per round.
      expect(await store.load('today-round-1'), isNotNull);
      expect(await store.load('today-round-2'), isNull);
      await _findPair(tester, 'Watering can');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carry on'));
      await tester.pumpAndSettle();
      expect(await store.load('today-round-1'), isNull);
      handle.dispose();
    }, skip: !gmRedesign);

    testWidgets('a break on a finished board names the next round', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          roundLabel: 'Round 1 of 3',
          onRoundFinished: () {},
          keepPictureOrder: true,
          breakRound: 1,
        ),
      );
      await tester.pumpAndSettle();
      Future<void> takeBreak() async {
        await tester.tap(find.bySemanticsLabel('Take a break'));
        await tester.pumpAndSettle();
      }

      // Unfinished, this round is the one waiting.
      await _findPair(tester, 'Rose');
      await tester.pumpAndSettle();
      await takeBreak();
      expect(find.text('Round 1 of 3 is waiting.'), findsOneWidget);
      await tester.tap(find.text('Carry on'));
      await tester.pumpAndSettle();

      // Finished, it is the next round that waits.
      await _findPair(tester, 'Watering can');
      await tester.pumpAndSettle();
      await takeBreak();
      expect(find.text('Round 1 of 3 is waiting.'), findsNothing);
      expect(find.text('Round 2 of 3 is waiting.'), findsOneWidget);
      handle.dispose();
    }, skip: !gmRedesign);

    group('Continue brings back the same board (QA 2026-12-14)', () {
      Future<void> open(WidgetTester tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(390, 844);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _app(
            roundLabel: 'Round 1 of 3',
            onRoundFinished: () {},
            keepPictureOrder: true,
            breakRound: 1,
            keepUntouchedBoard: true,
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('an untouched Today board keeps its layout', (tester) async {
        await open(tester);
        final saved = await const GentleSessionStore().load('today-round-1');
        expect(saved, isNotNull);
        expect(saved!.matched, isEmpty);
        final first = _layout(tester);
        // Opened again (Continue), the pictures are where they were. Five
        // tries, so a fresh shuffle cannot match by chance.
        for (var i = 0; i < 5; i++) {
          await open(tester);
          expect(_layout(tester), first);
        }
      }, skip: !gmRedesign);

      testWidgets('Start this round again keeps the new layout', (
        tester,
      ) async {
        await open(tester);
        await _findPair(tester, 'Rose');
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Take a break'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start this round again'));
        await tester.pumpAndSettle();
        final fresh = _layout(tester);
        final saved = await const GentleSessionStore().load('today-round-1');
        expect(saved!.matched, isEmpty);
        for (var i = 0; i < 3; i++) {
          await open(tester);
          expect(_layout(tester), fresh);
        }
      }, skip: !gmRedesign);

      testWidgets('matched pairs come back too', (tester) async {
        await open(tester);
        await _findPair(tester, 'Rose');
        await tester.pumpAndSettle();
        final layout = _layout(tester);
        await open(tester);
        expect(_layout(tester), layout);
        expect(
          tester
              .widgetList<MomentsPictureTile>(find.byType(MomentsPictureTile))
              .where((t) => t.state == MomentsTileState.matched),
          hasLength(2),
        );
      }, skip: !gmRedesign);

      testWidgets('a board saved before this change still comes back', (
        tester,
      ) async {
        // The record written by earlier builds: same format, with progress.
        SharedPreferences.setMockInitialValues({
          'gm.gentle.session.today-round-1':
              '{"v":1,"cards":["watering-can","rose","rose","watering-can"],'
              '"matched":[1,2],"selected":[]}',
        });
        await open(tester);
        expect(_layout(tester), [
          'Watering can',
          'Rose',
          'Rose',
          'Watering can',
        ]);
      }, skip: !gmRedesign);

      testWidgets('outside Today an untouched board is not kept', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(roundLabel: 'Round 1 of 3', onRoundFinished: () {}),
        );
        await tester.pumpAndSettle();
        expect(await const GentleSessionStore().load('today-round-1'), isNull);
      });
    });
  });
}
