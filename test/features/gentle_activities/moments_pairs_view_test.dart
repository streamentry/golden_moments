import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/models/gentle_board.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_pairs_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The shipped Moments families, so wrapping and overflow are measured with
/// real glyph widths rather than the wide square test font.
Future<void> _loadMomentsFonts() async {
  final atkinson = FontLoader(gmMFontFamily)
    ..addFont(
      rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
    );
  final charis = FontLoader(gmMDisplayFontFamily)
    ..addFont(rootBundle.load('assets/fonts/Charis-Bold.ttf'));
  await Future.wait([atkinson.load(), charis.load()]);
}

const _pictures = [
  ActivityPicture(id: 'rose', label: 'Rose', icon: Icons.local_florist),
  ActivityPicture(id: 'hat', label: 'Hat', icon: Icons.face),
  ActivityPicture(id: 'can', label: 'Watering can', icon: Icons.water_drop),
  ActivityPicture(id: 'cup', label: 'Teacup', icon: Icons.coffee),
  ActivityPicture(id: 'dog', label: 'Dog', icon: Icons.pets),
  ActivityPicture(id: 'car', label: 'Car', icon: Icons.directions_car),
];

const _idea = 'What catches your eye?';
final _calls = <String>[];

GentleBoard _board([int pairs = 2]) =>
    GentleBoard([for (final p in _pictures.take(pairs)) p.id]);

/// The indices of two tiles that show different pictures.
(int, int) _mismatch(GentleBoard board) {
  final other = board.cards.indexWhere((id) => id != board.cards.first);
  return (0, other);
}

/// The indices of the other tile with the same picture as [index].
int _partner(GentleBoard board, int index) =>
    board.cards.indexWhere((id) => id == board.cards[index], index + 1);

Future<void> _pump(
  WidgetTester tester,
  GentleBoard board, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
  bool keepVisible = true,
  bool ideaOpen = true,
  String? roundLabel,
  bool carryOn = false,
  String idea = _idea,
  EdgeInsets padding = EdgeInsets.zero,
  bool previewing = false,
  MomentsPairsFoil foil = MomentsPairsFoil.none,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        padding: padding,
        viewPadding: padding,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: gmBuildMomentsTheme(
          highContrast: false,
          area: GmMomentsArea.player,
        ),
        home: MomentsPairsView(
          board: board,
          pictures: {for (final p in _pictures) p.id: p},
          keepVisible: keepVisible,
          idea: idea,
          ideaOpen: ideaOpen,
          onTile: (i) => _calls.add('tile $i'),
          onTakeBreak: () => _calls.add('break'),
          onToggleIdea: () => _calls.add('idea'),
          onPlayAgain: () => _calls.add('again'),
          onDone: () => _calls.add('done'),
          roundLabel: roundLabel,
          onCarryOn: carryOn ? () => _calls.add('carry') : null,
          previewing: previewing,
          foil: foil,
        ),
      ),
    ),
  );
}

List<Rect> _tileRects(WidgetTester tester) => [
  for (final e in find.byType(MomentsPictureTile).evaluate())
    tester.getRect(find.byWidget(e.widget)),
];

void main() {
  setUpAll(_loadMomentsFonts);
  setUp(_calls.clear);

  testWidgets('the board asks for light status bar text on its green', (
    tester,
  ) async {
    await _pump(tester, _board());
    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    );
    expect(region.value, SystemUiOverlayStyle.light);
  });

  testWidgets('shows the heading, four tiles, the idea and Take a break', (
    tester,
  ) async {
    await _pump(tester, _board());
    expect(find.text('Find the two that match'), findsOneWidget);
    expect(find.byType(MomentsPictureTile), findsNWidgets(4));
    expect(find.text('Rose'), findsNWidgets(2));
    expect(find.text('Conversation idea'), findsOneWidget);
    expect(find.text(_idea), findsOneWidget);
    expect(find.text('Hide'), findsOneWidget);
    expect(find.text('Take a break'), findsOneWidget);
    // Nothing to finish yet, and nothing that counts or times.
    expect(find.text('Play again'), findsNothing);
    expect(find.byType(MomentsPrimaryButton), findsNothing);
  });

  testWidgets('tiles, Take a break and the idea call their actions', (
    tester,
  ) async {
    await _pump(tester, _board());
    await tester.tap(find.byType(MomentsPictureTile).at(2));
    await tester.tap(find.text('Take a break'));
    await tester.tap(find.text('Hide'));
    expect(_calls, ['tile 2', 'break', 'idea']);
  });

  testWidgets('a folded idea shows only its heading and Show', (tester) async {
    await _pump(tester, _board(), ideaOpen: false);
    expect(find.text('Conversation idea'), findsOneWidget);
    expect(find.text(_idea), findsNothing);
    expect(find.text('Show'), findsOneWidget);
  });

  testWidgets('two that differ: "Have another look." and nothing moves', (
    tester,
  ) async {
    final board = _board();
    await _pump(tester, board);
    final before = _tileRects(tester);
    final (a, b) = _mismatch(board);
    board
      ..tap(a)
      ..tap(b);
    await _pump(tester, board);
    expect(find.text('Have another look.'), findsOneWidget);
    expect(find.textContaining('wrong', findRichText: true), findsNothing);
    final tiles = tester
        .widgetList<MomentsPictureTile>(find.byType(MomentsPictureTile))
        .toList();
    expect(tiles[a].state, MomentsTileState.selected);
    expect(tiles[b].state, MomentsTileState.selected);
    expect(_tileRects(tester), before);
    // A wrong pair never carries the sign for a match.
    expect(
      find.byWidgetPredicate(
        (w) => w is MomentsIcon && w.icon == GmMIcon.check,
      ),
      findsNothing,
    );
  });

  testWidgets('every pair found: the end, with Play again and Done for now', (
    tester,
  ) async {
    final board = _board();
    await _pump(tester, board);
    final before = _tileRects(tester);
    final first = [0, _partner(board, 0)];
    final rest = [
      for (var i = 0; i < 4; i++)
        if (!first.contains(i)) i,
    ];
    [...first, ...rest].forEach(board.tap);
    expect(board.complete, isTrue);
    await _pump(tester, board);
    expect(find.text('All pairs together.'), findsOneWidget);
    expect(_tileRects(tester), before);
    final tiles = tester.widgetList<MomentsPictureTile>(
      find.byType(MomentsPictureTile),
    );
    expect(tiles.every((t) => t.state == MomentsTileState.matched), isTrue);
    expect(tiles.every((t) => t.onTap == null), isTrue);
    expect(tiles.first.semanticsLabel, endsWith(', Matched'));
    await tester.scrollUntilVisible(
      find.text('Done for now'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Play again'));
    await tester.tap(find.text('Done for now'));
    expect(_calls, ['again', 'done']);
  });

  testWidgets('face-down tiles never show or name their picture', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _board(), keepVisible: false);
    expect(find.text('Rose'), findsNothing);
    expect(find.text('Hat'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Rose|Hat')), findsNothing);
    expect(find.bySemanticsLabel('Hidden picture, tile 1'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a face-down card back fills the whole tile (hi-fi 49)', (
    tester,
  ) async {
    await _pump(tester, _board(), keepVisible: false);
    final tile = tester.getRect(find.byType(MomentsPictureTile).first);
    final back = tester.getRect(
      find
          .descendant(
            of: find.byType(MomentsPictureTile).first,
            matching: find.byType(CustomPaint),
          )
          .last,
    );
    // Only the 8 pt inset is left around the back; no room for a name.
    expect(back.left - tile.left, moreOrLessEquals(gmMTileInset, epsilon: 1));
    expect(tile.right - back.right, moreOrLessEquals(gmMTileInset, epsilon: 1));
    expect(back.top - tile.top, moreOrLessEquals(gmMTileInset, epsilon: 1));
    expect(
      tile.bottom - back.bottom,
      lessThanOrEqualTo(gmMTileInset + gmMLedge + 1),
    );
  });

  testWidgets('six tiles on a phone fill the board in two wide columns '
      '(hi-fi 48)', (tester) async {
    await _pump(tester, _board(3));
    final rects = _tileRects(tester);
    expect(rects, hasLength(6));
    expect({for (final r in rects) r.left}, hasLength(2));
    final sheet = tester.getRect(find.byType(Scrollable).first);
    final inner = sheet.width - gmMSheetInset * 2;
    expect(
      rects.first.width * 2 + gmMTileGap,
      moreOrLessEquals(inner, epsilon: 2),
    );
    // Wider than tall pictures are fine; the board still fits without
    // scrolling.
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(scroll.position.maxScrollExtent, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('while a face-down board shows its pictures, the title '
      'invites a look and no tile can be picked', (tester) async {
    // The page shows the pictures while it previews.
    await _pump(tester, _board(), previewing: true);
    expect(find.text('Have a look first.'), findsOneWidget);
    expect(find.text('Rose'), findsWidgets);
    await tester.tap(find.byType(MomentsPictureTile).first);
    expect(_calls, isEmpty);
  });

  testWidgets('a visible tile is named with its position', (tester) async {
    final handle = tester.ensureSemantics();
    final board = _board();
    await _pump(tester, board);
    final name = _pictures.firstWhere((p) => p.id == board.cards.first).label;
    expect(find.bySemanticsLabel('$name, tile 1'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('Vietnamese copy is used in Vietnamese', (tester) async {
    await _pump(tester, _board(), locale: const Locale('vi'));
    expect(find.text('Tìm hai hình giống nhau'), findsOneWidget);
    expect(find.text('Nghỉ một chút'), findsOneWidget);
    expect(find.text('Gợi ý trò chuyện'), findsOneWidget);
    expect(find.text('Ẩn'), findsOneWidget);
  });

  group('fits every screen', () {
    for (final size in const [
      Size(320, 568),
      Size(375, 667),
      Size(390, 844),
      Size(820, 1180),
      Size(1180, 820),
    ]) {
      for (final pairs in [2, 6]) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('$size, ${pairs * 2} tiles, ${scale * 100}% text', (
            tester,
          ) async {
            await _pump(tester, _board(pairs), size: size, textScale: scale);
            expect(tester.takeException(), isNull);
            final tiles = _tileRects(tester);
            // Every tile at least the minimum, none overlapping.
            for (final r in tiles) {
              expect(r.width, greaterThanOrEqualTo(gmMTileMin));
            }
            for (var i = 0; i < tiles.length; i++) {
              for (var j = i + 1; j < tiles.length; j++) {
                expect(tiles[i].overlaps(tiles[j]), isFalse);
              }
            }
            // iPad upright keeps an unseen copy of the open idea to hold its
            // room; the real box is the last one.
            await tester.scrollUntilVisible(
              find.text('Conversation idea').last,
              100,
              scrollable: find.byType(Scrollable).first,
            );
            expect(
              find.text('Conversation idea').hitTestable(),
              findsOneWidget,
            );
          });
        }
      }
    }

    testWidgets('on a phone at 100% four tiles and the idea need no scroll', (
      tester,
    ) async {
      await _pump(tester, _board());
      expect(find.text(_idea).hitTestable(), findsOneWidget);
      expect(find.text('Take a break').hitTestable(), findsOneWidget);
      final viewport = tester.getRect(find.byType(Scrollable).first);
      expect(
        tester.getRect(find.text(_idea)).bottom,
        lessThanOrEqualTo(viewport.bottom),
      );
    });

    testWidgets('every row is full on a wide screen', (tester) async {
      for (final (pairs, columns) in [(2, 2), (3, 3), (4, 4), (6, 4)]) {
        await _pump(tester, _board(pairs), size: const Size(1180, 820));
        final rows = <double, int>{};
        for (final r in _tileRects(tester)) {
          rows.update(r.top, (n) => n + 1, ifAbsent: () => 1);
        }
        expect(rows.values.toSet(), {columns}, reason: '${pairs * 2} tiles');
      }
    });

    testWidgets('a wide screen uses more columns', (tester) async {
      await _pump(tester, _board(6), size: const Size(1180, 820));
      final tops = _tileRects(tester).map((r) => r.top).toSet();
      expect(tops.length, lessThanOrEqualTo(3));
    });
  });

  group('foil of a scene with sound and movement', () {
    Iterable<MomentsFoilPainter> painters(WidgetTester tester) => [
      for (final e in find.byType(CustomPaint).evaluate())
        if ((e.widget as CustomPaint).foregroundPainter
            case final MomentsFoilPainter p)
          p,
    ];

    testWidgets('none by default', (tester) async {
      await _pump(tester, _board());
      expect(painters(tester), isEmpty);
    });

    testWidgets('face up: one frame on the sheet, fading from the top, and '
        'the tiles do not move', (tester) async {
      await _pump(tester, _board());
      final plain = _tileRects(tester);
      await _pump(tester, _board(), foil: MomentsPairsFoil.sheet);
      expect(painters(tester).single.fade, MomentsFoilFade.fromTop);
      expect(_tileRects(tester), plain);
    });

    testWidgets('face down: every card back, none on the sheet', (
      tester,
    ) async {
      await _pump(
        tester,
        _board(),
        keepVisible: false,
        foil: MomentsPairsFoil.cards,
      );
      final cards = find.byType(MomentsPictureTile).evaluate().length;
      final found = painters(tester).toList();
      expect(found, hasLength(cards));
      expect(found.every((p) => p.fade == MomentsFoilFade.none), isTrue);
    });
  });

  group('on an iPad', () {
    const portrait = Size(820, 1180);
    const landscape = Size(1180, 820);

    List<Rect> columnsOf(WidgetTester tester) => _tileRects(tester);

    testWidgets('upright: four tiles up to 320, idea under the board', (
      tester,
    ) async {
      await _pump(tester, _board(), size: portrait);
      final tiles = columnsOf(tester);
      for (final r in tiles) {
        expect(r.width, gmMTabletTileMaxPortrait);
      }
      final board = tiles.fold<Rect>(
        tiles.first,
        (a, b) => a.expandToInclude(b),
      );
      expect(board.width, 2 * gmMTabletTileMaxPortrait + gmMTileGap);
      expect(board.center.dx, closeTo(410, 1));
      // Heading, board and idea share the board's column.
      final heading = tester.getRect(find.text('Find the two that match'));
      final idea = tester.getRect(find.byType(MomentsPromptBox).last);
      expect(heading.left, closeTo(board.left, 1));
      expect(idea.left, closeTo(board.left, 1));
      expect(idea.width, closeTo(board.width, 1));
      expect(idea.top, greaterThan(board.bottom));
    });

    testWidgets('upright: as the hi-fi, the idea keeps to the bottom of the '
        'sheet and the board is centred above it', (tester) async {
      await _pump(tester, _board(), size: portrait);
      final tiles = columnsOf(tester);
      final board = tiles.fold<Rect>(
        tiles.first,
        (a, b) => a.expandToInclude(b),
      );
      final heading = tester.getRect(find.text('Find the two that match'));
      final idea = tester.getRect(find.byType(MomentsPromptBox).last);
      expect(portrait.height - idea.bottom, gmMSheetInset);
      final sheetTop = tester
          .getTopLeft(find.byType(SingleChildScrollView).first)
          .dy;
      // The bottom block keeps the room of the open idea or the end
      // buttons, whichever is taller; the board is centred above it.
      final block = tester.getRect(
        find
            .ancestor(
              of: find.byType(MomentsPromptBox).last,
              matching: find.byType(Stack),
            )
            .first,
      );
      expect(block.bottom, idea.bottom);
      final above = heading.top - (sheetTop + gmMSheetInset);
      final below = block.top - gmMSheetInset - board.bottom;
      expect(above, closeTo(below, 1));
      expect(above, greaterThan(gmMSheetInset));
    });

    testWidgets('upright: folding the idea or finishing never moves a tile', (
      tester,
    ) async {
      for (final carry in [true, false]) {
        await _pump(tester, _board(), size: portrait, carryOn: carry);
        final open = _tileRects(tester);
        final heading = tester.getRect(find.text('Find the two that match'));
        await _pump(
          tester,
          _board(),
          size: portrait,
          ideaOpen: false,
          carryOn: carry,
        );
        expect(_tileRects(tester), open);
        final done = _board();
        for (var i = 0; i < 2; i++) {
          final first = done.cards.indexWhere((id) => id == _pictures[i].id);
          done
            ..tap(first)
            ..tap(_partner(done, first));
        }
        await _pump(tester, done, size: portrait, carryOn: carry);
        expect(_tileRects(tester), open);
        expect(tester.getRect(find.text('All pairs together.')), heading);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('upright: 12 tiles are 4 × 3, 8 tiles 4 × 2', (tester) async {
      for (final (pairs, rows) in [(6, 3), (4, 2)]) {
        await _pump(tester, _board(pairs), size: portrait);
        final tops = <double, int>{};
        for (final r in _tileRects(tester)) {
          tops.update(r.top, (n) => n + 1, ifAbsent: () => 1);
        }
        expect(tops.length, rows, reason: '${pairs * 2} tiles');
        expect(tops.values.toSet(), {4});
      }
      // Level 5 keeps the size of level 6's tiles at the same width.
      expect(tester.takeException(), isNull);
    });

    testWidgets('on its side: the idea is a 340 column beside the board', (
      tester,
    ) async {
      await _pump(tester, _board(), size: landscape);
      final tiles = _tileRects(tester);
      for (final r in tiles) {
        expect(r.width, lessThanOrEqualTo(gmMTabletTileMaxLandscape));
      }
      final board = tiles.fold<Rect>(
        tiles.first,
        (a, b) => a.expandToInclude(b),
      );
      final idea = tester.getRect(find.byType(MomentsPromptBox).last);
      expect(idea.width, gmMIdeaColumn);
      expect(idea.left, greaterThan(board.right));
      expect(idea.top, closeTo(board.top, 1));
      // The idea hugs its content rather than stretching to the board.
      expect(idea.height, lessThan(board.height));
    });

    testWidgets('on its side: hiding the idea folds the column; the board '
        'stays put', (tester) async {
      await _pump(tester, _board(), size: landscape);
      final open = _tileRects(tester);
      await _pump(tester, _board(), size: landscape, ideaOpen: false);
      final folded = _tileRects(tester);
      // Folding never moves or resizes a tile.
      expect(folded, open);
      final board = folded.fold<Rect>(
        folded.first,
        (a, b) => a.expandToInclude(b),
      );
      expect(find.text('Show'), findsOneWidget);
      // Show is never alone: the folded box keeps its "Conversation idea"
      // line, as upright (QA 2026-12-14).
      expect(find.text('Conversation idea'), findsOneWidget);
      expect(find.text(_idea), findsNothing);
      // The folded box is on screen without scrolling, where the column
      // was: right of the board, level with its top.
      expect(find.text('Show').hitTestable(), findsOneWidget);
      final box = tester.getRect(find.byType(MomentsPromptBox));
      expect(box.bottom, lessThanOrEqualTo(820));
      expect(box.left, greaterThan(board.right));
      expect(box.top, closeTo(board.top, 1));
      expect(box.width, gmMIdeaColumn);
      final show = tester.getRect(find.byType(MomentsOutlineButton));
      expect(box.contains(show.center), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Take a break and the Round chip stay on the top row', (
      tester,
    ) async {
      await _pump(
        tester,
        _board(),
        size: landscape,
        roundLabel: 'Round 1 of 3',
      );
      final top = tester.getRect(find.text('Take a break'));
      final chip = tester.getRect(find.text('Round 1 of 3'));
      expect(top.top, lessThan(80));
      expect(chip.right, greaterThan(1100));
      expect(chip.top, lessThan(80));
    });

    for (final size in const [
      Size(820, 1180),
      Size(1180, 820),
      Size(1024, 1366),
      Size(1366, 1024),
      Size(507, 1180),
    ]) {
      for (final pairs in [2, 4, 6]) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('$size, ${pairs * 2} tiles, ${scale * 100}% text: '
              'no overflow', (tester) async {
            await _pump(tester, _board(pairs), size: size, textScale: scale);
            expect(tester.takeException(), isNull);
            for (final r in _tileRects(tester)) {
              expect(r.width, greaterThanOrEqualTo(gmMTileMin));
            }
            expect(find.text('Find the two that match'), findsOneWidget);
          });
        }
      }
    }

    testWidgets('a Split View window 507 wide keeps the phone layout', (
      tester,
    ) async {
      await _pump(tester, _board(), size: const Size(507, 1180));
      final idea = tester.getRect(find.byType(MomentsPromptBox).last);
      final board = _tileRects(tester).fold<Rect>(
        Rect.zero,
        (a, b) => a == Rect.zero ? b : a.expandToInclude(b),
      );
      expect(idea.top, greaterThan(board.bottom));
      expect(idea.width, lessThan(507));
    });

    testWidgets('rotating keeps the same tiles in the same order', (
      tester,
    ) async {
      final board = _board(3);
      final first = board.cards.first;
      board.tap(0);
      await _pump(tester, board, size: portrait);
      final before = [
        for (final e in find.byType(MomentsPictureTile).evaluate())
          (e.widget as MomentsPictureTile).label,
      ];
      await _pump(tester, board, size: landscape);
      final after = [
        for (final e in find.byType(MomentsPictureTile).evaluate())
          (e.widget as MomentsPictureTile).label,
      ];
      expect(after, before);
      expect(board.cards.first, first);
      expect(board.isSelected(0), isTrue);
      expect(
        [
          for (final e in find.byType(MomentsPictureTile).evaluate())
            (e.widget as MomentsPictureTile).state,
        ].first,
        MomentsTileState.selected,
      );
    });
  });

  group('a Today round', () {
    GentleBoard finished() {
      final board = _board();
      for (var i = 0; i < 2; i++) {
        final first = board.cards.indexWhere((id) => id == _pictures[i].id);
        board
          ..tap(first)
          ..tap(_partner(board, first));
      }
      return board;
    }

    testWidgets('shows the round chip at the top end, Take a break at start', (
      tester,
    ) async {
      await _pump(tester, _board(), roundLabel: 'Round 1 of 3');
      expect(find.text('Round 1 of 3'), findsOneWidget);
      final chip = tester.getRect(find.byType(MomentsChip));
      final button = tester.getRect(find.text('Take a break'));
      expect(chip.left, greaterThan(button.right));
      expect(tester.takeException(), isNull);
    });

    testWidgets('no chip without a round label', (tester) async {
      await _pump(tester, _board());
      expect(find.byType(MomentsChip), findsNothing);
    });

    testWidgets('a finished board drops the idea, so Carry on never cuts '
        'it in half', (tester) async {
      await _pump(
        tester,
        finished(),
        roundLabel: 'Round 2 of 3',
        carryOn: true,
      );
      expect(find.text('Conversation idea'), findsNothing);
      // Nothing is left behind the pinned button: the page does not scroll.
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scroll.position.maxScrollExtent, 0);
    });

    testWidgets('Carry on ends 24 above the screen edge, over the home '
        'indicator area, as in the hi-fi', (tester) async {
      await _pump(
        tester,
        finished(),
        roundLabel: 'Round 1 of 3',
        carryOn: true,
        padding: const EdgeInsets.only(top: 47, bottom: 34),
      );
      final button = tester.getRect(find.byType(MomentsPrimaryButton));
      expect(844 - button.bottom, gmMSheetInset);
    });

    testWidgets('iPad on its side: Carry on sits under the board, never '
        'over the bottom row', (tester) async {
      for (final size in const [Size(1180, 820), Size(1366, 1024)]) {
        await _pump(
          tester,
          finished(),
          size: size,
          roundLabel: 'Round 1 of 3',
          carryOn: true,
        );
        final button = tester.getRect(find.byType(MomentsPrimaryButton));
        final lowest = _tileRects(tester).map((r) => r.bottom).reduce(max);
        expect(button.top, greaterThanOrEqualTo(lowest), reason: '$size');
      }
    });

    testWidgets('Carry on shows only when the board is complete', (
      tester,
    ) async {
      await _pump(tester, _board(), roundLabel: 'Round 1 of 3', carryOn: true);
      expect(find.text('Carry on'), findsNothing);
      await _pump(
        tester,
        finished(),
        roundLabel: 'Round 1 of 3',
        carryOn: true,
      );
      expect(find.text('Carry on'), findsOneWidget);
      expect(find.text('Play again'), findsNothing);
      expect(find.text('Done for now'), findsNothing);
      expect(find.byType(MomentsPrimaryButton), findsOneWidget);
      await tester.ensureVisible(find.text('Carry on'));
      await tester.tap(find.text('Carry on'));
      expect(_calls, ['carry']);
    });

    for (final size in const [
      Size(320, 568),
      Size(375, 667),
      Size(390, 844),
      Size(820, 1180),
      Size(1180, 820),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('fits $size at ${scale * 100}% text', (tester) async {
          await _pump(
            tester,
            finished(),
            size: size,
            textScale: scale,
            roundLabel: 'Round 3 of 3',
            carryOn: true,
            locale: const Locale('vi'),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('pinned bars and a steady board', () {
    GentleBoard finished() {
      final board = _board();
      for (var i = 0; i < 2; i++) {
        final first = board.cards.indexWhere((id) => id == _pictures[i].id);
        board
          ..tap(first)
          ..tap(_partner(board, first));
      }
      return board;
    }

    // iPhone 17 and 17e with the home indicator.
    for (final size in const [Size(402, 874), Size(390, 844)]) {
      for (final carry in [true, false]) {
        testWidgets('$size: finishing moves nothing above the board'
            '${carry ? ' (Today)' : ''}', (tester) async {
          const inset = EdgeInsets.only(top: 59, bottom: 34);
          final label = carry ? 'Round 1 of 3' : null;
          await _pump(
            tester,
            _board(),
            size: size,
            padding: inset,
            roundLabel: label,
            carryOn: carry,
          );
          final bar = tester.getRect(find.text('Take a break'));
          final tiles = _tileRects(tester);
          final heading = tester.getRect(find.text('Find the two that match'));
          await _pump(
            tester,
            finished(),
            size: size,
            padding: inset,
            roundLabel: label,
            carryOn: carry,
          );
          expect(tester.takeException(), isNull);
          expect(tester.getRect(find.text('Take a break')), bar);
          expect(tester.getRect(find.text('All pairs together.')), heading);
          expect(_tileRects(tester), tiles);
          // The last button is fully on screen above the home indicator.
          final last = find.text(carry ? 'Carry on' : 'Done for now');
          expect(find.text(carry ? 'Carry on' : 'Play again'), findsOneWidget);
          expect(
            tester.getRect(last).bottom,
            lessThanOrEqualTo(size.height - 34),
          );
          expect(last.hitTestable(), findsOneWidget);
        });
      }
    }

    testWidgets('tiles fill the sheet and ignore the idea length', (
      tester,
    ) async {
      await _pump(tester, _board());
      final short = _tileRects(tester);
      await _pump(tester, _board(), idea: '$_idea ' * 12);
      expect(_tileRects(tester), short);
      // Two columns across the sheet, 24 in from each side.
      final left = short.map((r) => r.left).reduce((a, b) => a < b ? a : b);
      final right = short.map((r) => r.right).reduce((a, b) => a > b ? a : b);
      expect(left, closeTo(gmMSheetInset, 14));
      expect(390 - right, closeTo(gmMSheetInset, 14));
    });

    testWidgets('at large text the board keeps its size and the bars stay', (
      tester,
    ) async {
      await _pump(tester, _board(), roundLabel: 'Round 1 of 3');
      final tile = _tileRects(tester).first;
      await _pump(tester, _board(), roundLabel: 'Round 1 of 3', textScale: 3.1);
      expect(_tileRects(tester).first.width, tile.width);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await tester.pump();
      expect(find.text('Take a break').hitTestable(), findsOneWidget);
      expect(find.text('Round 1 of 3').hitTestable(), findsOneWidget);
    });

    testWidgets('Take a break and the round chip share height and centre', (
      tester,
    ) async {
      await _pump(tester, _board(), roundLabel: 'Round 1 of 3');
      final button = tester.getRect(
        find.ancestor(
          of: find.text('Take a break'),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final chip = tester.getRect(find.byType(MomentsChip));
      expect(chip.height, button.height);
      expect(chip.center.dy, button.center.dy);
    });
  });

  group('large text (QA 2026-12-14)', () {
    GentleBoard finished() {
      final board = _board();
      for (var i = 0; i < 2; i++) {
        final first = board.cards.indexWhere((id) => id == _pictures[i].id);
        board
          ..tap(first)
          ..tap(_partner(board, first));
      }
      return board;
    }

    void expectLabelsClearOfCarryOn(WidgetTester tester) {
      final bar = tester.getRect(find.byType(MomentsPrimaryButton));
      for (final tile in _tileRects(tester)) {
        expect(tile.bottom, lessThanOrEqualTo(bar.top), reason: '$tile');
      }
    }

    for (final size in const [Size(390, 844), Size(402, 874)]) {
      testWidgets('$size at 200%: the board leaves room for Carry on', (
        tester,
      ) async {
        await _pump(
          tester,
          finished(),
          size: size,
          textScale: 2,
          roundLabel: 'Round 1 of 3',
          carryOn: true,
          padding: const EdgeInsets.only(top: 59, bottom: 34),
        );
        expect(tester.takeException(), isNull);
        expectLabelsClearOfCarryOn(tester);
      });
    }

    testWidgets('the board lays out again when the text size changes', (
      tester,
    ) async {
      await _pump(
        tester,
        finished(),
        roundLabel: 'Round 1 of 3',
        carryOn: true,
      );
      final before = _tileRects(tester);
      await _pump(
        tester,
        finished(),
        textScale: 2,
        roundLabel: 'Round 1 of 3',
        carryOn: true,
      );
      expect(_tileRects(tester), isNot(before));
      expectLabelsClearOfCarryOn(tester);
    });
  });
}
