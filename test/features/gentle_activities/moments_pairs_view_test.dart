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
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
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
          idea: _idea,
          ideaOpen: ideaOpen,
          onTile: (i) => _calls.add('tile $i'),
          onTakeBreak: () => _calls.add('break'),
          onToggleIdea: () => _calls.add('idea'),
          onPlayAgain: () => _calls.add('again'),
          onDone: () => _calls.add('done'),
          roundLabel: roundLabel,
          onCarryOn: carryOn ? () => _calls.add('carry') : null,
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
            await tester.scrollUntilVisible(
              find.text('Conversation idea'),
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
}
