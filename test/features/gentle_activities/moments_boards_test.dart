import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/board_pictures.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/models/gentle_board.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_pairs_view.dart';
import 'package:golden_moments/l10n/fallback_localizations.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

import 'moments_carer_harness.dart';

/// Boards of 4 to 24 pictures on every device, face up and face down
/// (DESIGN.md › Picture pairs boards).

typedef _Device = ({Size size, EdgeInsets safe, Map<int, int> columns});

const _devices = <String, _Device>{
  'iPhone SE': (
    size: Size(375, 667),
    safe: EdgeInsets.only(top: 20),
    columns: {4: 2, 6: 3, 8: 2, 12: 3, 16: 4},
  ),
  'iPhone 15 Pro': (
    size: Size(393, 852),
    safe: EdgeInsets.only(top: 59, bottom: 34),
    columns: {4: 2, 6: 2, 8: 2, 12: 3, 16: 4},
  ),
  'iPad upright': (
    size: Size(834, 1210),
    safe: EdgeInsets.only(top: 24, bottom: 20),
    columns: {4: 2, 6: 2, 8: 2, 12: 3, 16: 4, 24: 4},
  ),
  'iPad on its side': (
    size: Size(1210, 834),
    safe: EdgeInsets.only(top: 24, bottom: 20),
    columns: {4: 2, 6: 3, 8: 4, 12: 4, 16: 4, 24: 6},
  ),
};

List<ActivityPicture> _set(int pairs) => momentsDifferentPictures(
  momentsThemes.firstWhere((t) => t.id == 'animals').pictures,
  pairs,
);

GentleBoard _board(int pairs) =>
    GentleBoard([for (final p in _set(pairs)) p.id]);

Future<void> _pump(
  WidgetTester tester,
  GentleBoard board,
  _Device device, {
  bool keepVisible = true,
  double scale = 1,
  String language = 'en',
  bool? ideaOpen,
  List<ActivityPicture>? pictures,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = device.size;
  addTearDown(tester.view.reset);
  final pairs = board.cards.length ~/ 2;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: device.size,
        padding: device.safe,
        viewPadding: device.safe,
        textScaler: TextScaler.linear(scale),
        disableAnimations: true,
      ),
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          ...fallbackLocalizationsDelegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: gmBuildMomentsTheme(
          highContrast: false,
          area: GmMomentsArea.player,
        ),
        home: Builder(
          builder: (context) => MomentsPairsView(
            board: board,
            pictures: {for (final p in pictures ?? _set(pairs)) p.id: p},
            keepVisible: keepVisible,
            idea: 'Ask: “What do you like about this picture?”',
            ideaOpen:
                ideaOpen ??
                MomentsPairsView.ideaStartsOpen(context, board.cards.length),
            onTile: (_) {},
            onTakeBreak: () {},
            onToggleIdea: () {},
            onPlayAgain: () {},
            onDone: () {},
            onCarryOn: () {},
            round: 1,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

List<Rect> _tiles(WidgetTester tester) => [
  for (final e in find.byType(MomentsPictureTile).evaluate())
    tester.getRect(find.byWidget(e.widget)),
];

int _columns(List<Rect> tiles) => {for (final r in tiles) r.left}.length;

double _scroll(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .maxScrollExtent;

/// Every word of every name on the board is whole.
void _expectWholeNames(WidgetTester tester) {
  for (final e
      in find
          .descendant(
            of: find.byType(MomentsPictureTile),
            matching: find.byType(RichText),
          )
          .evaluate()) {
    final paragraph = e.renderObject! as RenderParagraph;
    expect(
      paragraph.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(paragraph.constraints.maxWidth + 0.5),
      reason: 'a word is broken in "${paragraph.text.toPlainText()}"',
    );
  }
}

void main() {
  setUpAll(loadMomentsFonts);

  _devices.forEach((name, device) {
    final tablet = device.size.shortestSide >= gmMTabletShortestSide;
    group(name, () {
      test('every offered count is checked', () {
        expect(device.columns.keys, [
          for (final p in momentsPairChoices(tablet: tablet)) p * 2,
        ]);
      });

      for (final MapEntry(key: count, value: columns)
          in device.columns.entries) {
        for (final up in [true, false]) {
          testWidgets('$count pictures, face ${up ? 'up' : 'down'}: rows, '
              'every text size and language', (tester) async {
            for (final language in ['en', 'de', 'vi']) {
              for (final scale in [1.0, 1.3, 2.0]) {
                final at = '$language ×$scale';
                await _pump(
                  tester,
                  _board(count ~/ 2),
                  device,
                  keepVisible: up,
                  scale: scale,
                  language: language,
                );
                expect(tester.takeException(), isNull, reason: at);
                final tiles = _tiles(tester);
                expect(tiles, hasLength(count));
                // A long name may give an iPhone SE two columns of six.
                expect(
                  _columns(tiles),
                  count == 6 && columns == 3 && !tablet ? anyOf(2, 3) : columns,
                  reason: at,
                );
                for (final r in tiles) {
                  expect(r.width, greaterThanOrEqualTo(gmMBoardTileMin));
                  expect(r.height, greaterThanOrEqualTo(gmMBoardTileMin));
                  expect(r.left, greaterThanOrEqualTo(0));
                  expect(r.right, lessThanOrEqualTo(device.size.width));
                }
                for (var i = 0; i < count; i++) {
                  for (var j = i + 1; j < count; j++) {
                    expect(tiles[i].overlaps(tiles[j]), isFalse);
                  }
                }
                _expectWholeNames(tester);
                // The whole board is on screen at every text size, so
                // nothing has to be remembered while scrolling. At the usual
                // size the rest is too, but for the last lines of a long
                // open idea.
                expect(
                  tiles.last.bottom,
                  lessThanOrEqualTo(device.size.height),
                  reason: at,
                );
                if (scale == 1) {
                  final open = find
                      .textContaining('What do you like')
                      .evaluate()
                      .isNotEmpty;
                  expect(_scroll(tester), open ? lessThan(40) : 0, reason: at);
                }
              }
            }
          });
        }

        testWidgets('$count pictures: no state moves or resizes a tile', (
          tester,
        ) async {
          final board = _board(count ~/ 2);
          await _pump(tester, board, device);
          final before = _tiles(tester);
          final other = board.cards.indexWhere((c) => c != board.cards.first);
          board.tap(0);
          await _pump(tester, board, device);
          expect(_tiles(tester), before, reason: 'one picked');
          board.tap(other);
          await _pump(tester, board, device);
          expect(_tiles(tester), before, reason: 'two that differ');
          board.turnBack();
          await _pump(tester, board, device, keepVisible: false);
          expect(_tiles(tester), before, reason: 'face down');
          for (final open in [true, false]) {
            await _pump(tester, board, device, ideaOpen: open);
            expect(_tiles(tester), before, reason: 'idea open: $open');
          }
          for (final id in board.cards.toSet()) {
            board
              ..tap(board.cards.indexOf(id))
              ..tap(board.cards.lastIndexOf(id));
          }
          expect(board.complete, isTrue);
          await _pump(tester, board, device);
          expect(_tiles(tester), before, reason: 'finished');
          expect(find.text('Continue').hitTestable(), findsOneWidget);
          final button = tester.getRect(find.byType(MomentsPrimaryButton).last);
          for (final tile in before) {
            expect(button.overlaps(tile), isFalse);
          }
        });
      }
    });
  });

  testWidgets('tiles are as large as in the drawings', (tester) async {
    const phone = (
      size: Size(402, 874),
      safe: EdgeInsets.only(top: 62, bottom: 34),
      columns: <int, int>{},
    );
    for (final (device, sizes) in [
      (phone, {8: 125.0, 12: 110.0, 16: 82.5}),
      (_devices['iPhone SE']!, {8: 89.0, 12: 89.0, 16: 75.75}),
      (_devices['iPad upright']!, {12: 203.0, 16: 187.0, 24: 131.0}),
      (_devices['iPad on its side']!, {12: 200.0, 16: 159.0, 24: 129.0}),
    ]) {
      for (final MapEntry(key: count, value: drawn) in sizes.entries) {
        await _pump(tester, _board(count ~/ 2), device);
        expect(
          _tiles(tester).first.width,
          closeTo(drawn, 3),
          reason: '$count on ${device.size}',
        );
      }
    }
  });

  testWidgets('only six pictures on a phone show their names; every tile '
      'speaks its own', (tester) async {
    final handle = tester.ensureSemantics();
    final cow = momentsThemes
        .firstWhere((t) => t.id == 'animals')
        .pictures
        .first
        .label;
    for (final MapEntry(key: name, value: device) in _devices.entries) {
      for (final count in device.columns.keys) {
        await _pump(tester, _board(count ~/ 2), device);
        final phone = !name.startsWith('iPad');
        expect(
          find.text(cow),
          count == 6 && phone ? findsNWidgets(2) : findsNothing,
          reason: '$count on $name',
        );
        expect(
          find.bySemanticsLabel(RegExp('^$cow, tile')),
          findsNWidgets(2),
          reason: '$count on $name',
        );
      }
    }
    handle.dispose();
  });

  testWidgets('a picture over a long name stays square', (tester) async {
    final garden = momentsThemes.firstWhere((t) => t.id == 'garden').pictures;
    final long = [
      for (final id in ['cactus', 'bee', 'butterfly'])
        garden.firstWhere((p) => p.id == id),
    ];
    for (final name in ['iPhone SE', 'iPhone 15 Pro']) {
      for (final scale in [1.0, 1.3, 2.0]) {
        await _pump(
          tester,
          GentleBoard([for (final p in long) p.id]),
          _devices[name]!,
          scale: scale,
          pictures: long,
        );
        expect(find.text(long.first.label), findsNWidgets(2));
        for (final e in find.byType(MomentsPictureTile).evaluate()) {
          final tile = find.byWidget(e.widget);
          final picture = tester.getSize(
            find.descendant(of: tile, matching: find.byType(ClipRRect)).first,
          );
          expect(picture.width, closeTo(picture.height, 0.6));
          if (scale == 1) {
            expect(picture.width, greaterThan(90), reason: name);
          }
        }
      }
    }
  });

  testWidgets('a board of 24 opened on a phone still plays', (tester) async {
    await _pump(tester, _board(12), _devices['iPhone SE']!);
    expect(tester.takeException(), isNull);
    expect(_columns(_tiles(tester)), 4);
    expect(find.text('Take a break').hitTestable(), findsOneWidget);
  });

  testWidgets('a phone on its side keeps the board in two rows', (
    tester,
  ) async {
    const device = (
      size: Size(852, 393),
      safe: EdgeInsets.fromLTRB(59, 0, 59, 21),
      columns: <int, int>{},
    );
    for (final pairs in momentsPhonePairChoices) {
      await _pump(tester, _board(pairs), device);
      expect(tester.takeException(), isNull);
      expect({for (final r in _tiles(tester)) r.top}, hasLength(2));
    }
  });

  testWidgets('a picked tile has a dark line inside its white frame', (
    tester,
  ) async {
    final board = _board(2);
    await _pump(tester, board, _devices['iPhone 15 Pro']!);
    BoxBorder? line(int tile) => tester
        .widgetList<AnimatedContainer>(
          find.descendant(
            of: find.byType(MomentsPictureTile).at(tile),
            matching: find.byType(AnimatedContainer),
          ),
        )
        .map((c) => c.foregroundDecoration)
        .whereType<BoxDecoration>()
        .single
        .border;
    expect(line(0)!.top.color.a, 0);
    board.tap(0);
    await _pump(tester, board, _devices['iPhone 15 Pro']!);
    expect(line(0)!.top.color.a, 1);
    expect(line(0)!.top.color.computeLuminance(), lessThan(0.1));
    expect(line(1)!.top.color.a, 0);
  });
}
