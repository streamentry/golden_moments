import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_rounds.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/models/gentle_board.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_picture_rounds_page.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

List<ActivityPicture> _some(int count) => [
  for (var i = 0; i < count; i++)
    ActivityPicture(id: 'p$i', label: 'Picture $i'),
];

Set<String> _ids(Iterable<ActivityPicture> pictures) => {
  for (final p in pictures) p.id,
};

final MomentsTheme _animals = momentsThemes.firstWhere(
  (t) => t.id == 'animals',
);

final Finder _tiles = find.byType(MomentsPictureTile);

List<String> _onBoard(WidgetTester tester) => [
  for (final tile in tester.widgetList<MomentsPictureTile>(_tiles))
    (tile.image! as AssetImage).assetName,
];

/// The picture shown on its own.
String _large(WidgetTester tester) =>
    (tester.widget<MomentsPhotoArea>(find.byType(MomentsPhotoArea)).photo
            as AssetImage)
        .assetName;

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _pair(WidgetTester tester, String image) async {
  final images = _onBoard(tester);
  await tester.tap(_tiles.at(images.indexOf(image)));
  await tester.pumpAndSettle();
  await tester.tap(_tiles.at(images.lastIndexOf(image)));
  await tester.pumpAndSettle();
}

Future<void> _finish(WidgetTester tester) async {
  for (final image in _onBoard(tester).toSet()) {
    await _pair(tester, image);
  }
}

void main() {
  group('which pictures', () {
    test('three rounds have different ones while there are enough', () {
      for (var seed = 0; seed < 40; seed++) {
        final rounds = MomentsPictureRounds(_some(9), random: Random(seed));
        final first = rounds.first(4);
        rounds.played(_ids(first));
        final large1 = rounds.largeOf(_ids(first), rounds.pool)!;
        final second = rounds.second(4);
        expect(second, hasLength(4));
        expect(_ids(first).intersection(_ids(second)), isEmpty);
        rounds.played(_ids(second));
        final large2 = rounds.largeOf(_ids(second), rounds.pool)!;
        expect(_ids(second), contains(large2.id));
        final last = rounds.last()!;
        expect({..._ids(first), ..._ids(second)}, isNot(contains(last.id)));
        expect({large1.id, large2.id, last.id}, hasLength(3));
      }
    });

    test('a set too small repeats as few as it can, never a smaller board', () {
      for (var seed = 0; seed < 40; seed++) {
        final rounds = MomentsPictureRounds(_some(10), random: Random(seed));
        final first = _ids(rounds.first(8));
        rounds.played(first);
        final large1 = rounds.largeOf(first, rounds.pool)!;
        final second = _ids(rounds.second(8));
        expect(second, hasLength(8));
        expect(second.difference(first), hasLength(2));
        rounds.played(second);
        final large2 = rounds.largeOf(second, rounds.pool)!;
        expect({large1.id, large2.id, rounds.last()!.id}, hasLength(3));
      }
    });

    test('two and three family photos fill every round', () {
      for (final count in [2, 3]) {
        for (var seed = 0; seed < 20; seed++) {
          final rounds = MomentsPictureRounds(
            _some(count),
            random: Random(seed),
          );
          final large = <String>{};
          for (final board in [rounds.first, rounds.second]) {
            final ids = _ids(board(count));
            expect(ids, hasLength(count));
            rounds.played(ids);
            large.add(rounds.largeOf(ids, rounds.pool)!.id);
          }
          large.add(rounds.last()!.id);
          expect(large, hasLength(count));
        }
      }
    });

    test('Play again prefers what the game before did not have', () {
      for (var seed = 0; seed < 40; seed++) {
        final rounds = MomentsPictureRounds(
          _some(8),
          before: {'p0', 'p1', 'p2', 'p3'},
          random: Random(seed),
        );
        final first = _ids(rounds.first(2));
        rounds.played(first);
        final second = _ids(rounds.second(2));
        expect({...first, ...second}, {'p4', 'p5', 'p6', 'p7'});
      }
    });

    test('a file that cannot be opened is not picked again', () {
      final rounds = MomentsPictureRounds(_some(3), random: Random(1))
        ..played(['p0', 'p2'], unreadable: ['p1']);
      expect(_ids(rounds.second(3)), {'p0', 'p2'});
      expect(rounds.largeOf(['p1', 'p2'], rounds.pool)!.id, 'p2');
      expect(rounds.last()!.id, isNot('p1'));
    });

    test('boards of The old days keep things that look alike apart', () {
      final cars = momentsOldDaysPictures['old-days-travel']!.values.first;
      for (var seed = 0; seed < 40; seed++) {
        final rounds = MomentsPictureRounds(cars, random: Random(seed));
        final first = _ids(rounds.first(4));
        rounds.played(first);
        for (final board in [first, _ids(rounds.second(4))]) {
          expect(
            board.where(
              {'old-travel-eu-family-car', 'old-travel-eu-small-car'}.contains,
            ),
            hasLength(1),
          );
        }
      }
    });
  });

  group('playing', () {
    late int played;

    Future<void> open(
      WidgetTester tester, {
      int pairs = 2,
      Size size = const Size(390, 844),
      List<ActivityPicture>? pictures,
      Locale locale = const Locale('en'),
    }) async {
      await const GentlePreferencesStore().save(
        GentlePreferences(pairs: pairs),
      );
      await tester.pumpWidget(const SizedBox());
      await pumpCarer(
        tester,
        MomentsPictureRoundsPage(
          key: UniqueKey(),
          pictures: pictures ?? _animals.photoStylePictures,
          theme: _animals,
          sessionKey: 'photo-style-animals',
          ideas: _animals.pictureIdeas,
          onRoundPlayed: () => played++,
          clock: () => DateTime(2026, 12, 26),
        ),
        size: size,
        locale: locale,
      );
      await tester.pumpAndSettle();
    }

    setUp(() {
      played = 0;
      SharedPreferences.setMockInitialValues({});
    });

    for (final size in const [
      Size(375, 667),
      Size(390, 844),
      Size(834, 1210),
      Size(1210, 834),
    ]) {
      testWidgets('three rounds at $size: pictures whole, one day in History, '
          'and Play again with others', (tester) async {
        await open(tester, pairs: 3, size: size);
        final shown = <String>{};
        final large = <String>{};
        for (var round = 1; round <= 2; round++) {
          expect(find.bySemanticsLabel('Round $round of 3'), findsOneWidget);
          final board = _onBoard(tester).toSet();
          expect(board, hasLength(3));
          expect(board.intersection(shown), isEmpty);
          shown.addAll(board);
          await _finish(tester);
          await _tap(tester, 'Continue');
          expect(board, contains(_large(tester)));
          large.add(_large(tester));
          expect(find.text('Round $round of 3'), findsOneWidget);
          expect(find.text('Conversation idea'), findsOneWidget);
          await _tap(tester, 'Next round');
        }
        expect(_tiles, findsNothing);
        large.add(_large(tester));
        expect(large, hasLength(3));
        expect(shown, isNot(contains(_large(tester))));
        expect(played, 2);
        expect((await const MomentHistoryStore().load()).days, isEmpty);
        await _tap(tester, 'Done');
        expect((await const MomentHistoryStore().load()).days, hasLength(1));
        expect(
          find.text('The animal pictures are together again.'),
          findsOneWidget,
        );
        shown.add(_large(tester));
        await _tap(tester, 'Play again');
        expect(find.bySemanticsLabel('Round 1 of 3'), findsOneWidget);
        expect(_onBoard(tester).toSet().intersection(shown), isEmpty);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('24 tiles from a small set: both boards are full', (
      tester,
    ) async {
      await open(
        tester,
        pairs: 12,
        size: const Size(834, 1210),
        pictures: _animals.photoStylePictures.take(14).toList(),
      );
      expect(_tiles, findsNWidgets(24));
      await _finish(tester);
      await _tap(tester, 'Continue');
      await _tap(tester, 'Next round');
      expect(_tiles, findsNWidgets(24));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a name of the library starts with a capital as a title', (
      tester,
    ) async {
      // In Vietnamese the library has "bò" for the cow.
      final cow = _animals.pictures.firstWhere((p) => p.id == 'cow');
      final dog = _animals.pictures.firstWhere((p) => p.id == 'dog');
      await const GentleSessionStore().save(
        'photo-style-animals',
        GentleSession.fromBoard(GentleBoard([cow.id, dog.id])),
      );
      await open(tester, pictures: [cow, dog], locale: const Locale('vi'));
      await _finish(tester);
      await _tap(tester, 'Chơi tiếp');
      expect(
        find.text(_large(tester) == cow.asset ? 'Bò' : 'Con chó'),
        findsOneWidget,
      );
      expect(find.text('bò'), findsNothing);
    });

    testWidgets('a break in every step comes back to it', (tester) async {
      await open(tester);
      late String ofRound;
      Future<void> pause(String? waiting) async {
        await _tap(tester, 'Take a break');
        // A picture of the game, never the painted scene; the same each time
        // in a round, and the one shown after the board.
        final onBreak = _large(tester);
        expect(onBreak, contains('photo_style/'));
        await _tap(tester, 'Continue');
        if (_tiles.evaluate().isNotEmpty) {
          expect(_onBoard(tester), contains(onBreak));
        }
        await _tap(tester, 'Take a break');
        expect(_large(tester), onBreak);
        ofRound = onBreak;
        expect(
          find.textContaining('Round'),
          waiting == null ? findsNothing : findsOneWidget,
        );
        if (waiting != null) {
          expect(find.textContaining(waiting), findsOneWidget);
        }
        await _tap(tester, 'Continue');
      }

      for (final round in [1, 2]) {
        final board = _onBoard(tester);
        await _pair(tester, board.first);
        await pause('$round');
        expect(_onBoard(tester), board);
        expect(
          tester
              .widgetList<MomentsPictureTile>(_tiles)
              .where((t) => t.state == MomentsTileState.matched),
          hasLength(2),
        );
        await _finish(tester);
        await _tap(tester, 'Continue');
        final picture = _large(tester);
        expect(picture, ofRound);
        await pause('${round + 1}');
        expect(_large(tester), picture);
        await _tap(tester, 'Next round');
      }
      final picture = _large(tester);
      await pause(null);
      expect(_large(tester), picture);
    });

    testWidgets('left in a round and opened again: round 1, and the board '
        'left is still there in its round', (tester) async {
      await open(tester);
      final first = _onBoard(tester);
      await _pair(tester, first.first);
      await open(tester);
      expect(_onBoard(tester), first);
      await _finish(tester);
      await _tap(tester, 'Continue');
      await _tap(tester, 'Next round');
      final second = _onBoard(tester);
      await _pair(tester, second.first);

      await open(tester);
      expect(find.bySemanticsLabel('Round 1 of 3'), findsOneWidget);
      expect(
        _onBoard(tester).toSet().intersection(second.toSet()),
        isEmpty,
        reason: 'they are waiting in round 2',
      );
      await _finish(tester);
      await _tap(tester, 'Continue');
      await _tap(tester, 'Next round');
      expect(_onBoard(tester), second);
      await _finish(tester);
      await _tap(tester, 'Continue');
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().where(
          (k) => k.startsWith(GentleSession.storageKeyPrefix),
        ),
        isEmpty,
      );
    });

    testWidgets('a board saved by an earlier version is round 1', (
      tester,
    ) async {
      final ids = [for (final p in _animals.photoStylePictures.take(3)) p.id];
      final saved = GentleBoard(ids);
      await const GentleSessionStore().save(
        'photo-style-animals',
        GentleSession.fromBoard(saved..tap(0)),
      );
      await open(tester);
      expect(find.bySemanticsLabel('Round 1 of 3'), findsOneWidget);
      expect(_tiles, findsNWidgets(6));
      final first = _onBoard(tester).toSet();
      await _finish(tester);
      await _tap(tester, 'Continue');
      await _tap(tester, 'Next round');
      expect(_tiles, findsNWidgets(4));
      expect(_onBoard(tester).toSet().intersection(first), isEmpty);
    });

    testWidgets('no conversation ideas anywhere when they are off', (
      tester,
    ) async {
      await const ConversationIdeasStore().save(enabled: false);
      await open(tester);
      for (var round = 1; round <= 2; round++) {
        expect(find.text('Conversation idea'), findsNothing);
        await _finish(tester);
        await _tap(tester, 'Continue');
        expect(find.text('Conversation idea'), findsNothing);
        await _tap(tester, 'Next round');
      }
      expect(find.text('Conversation idea'), findsNothing);
      await _tap(tester, 'Done');
      expect(find.text('Conversation idea'), findsNothing);
      await const ConversationIdeasStore().save(enabled: true);
    });

    testWidgets('large text: nothing breaks in any round', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, size: const Size(375, 667));
      for (var round = 1; round <= 2; round++) {
        for (final image in _onBoard(tester).toSet()) {
          final images = _onBoard(tester);
          for (final i in [images.indexOf(image), images.lastIndexOf(image)]) {
            await tester.ensureVisible(_tiles.at(i));
            await tester.pumpAndSettle();
            await tester.tap(_tiles.at(i));
            await tester.pumpAndSettle();
          }
        }
        await _tap(tester, 'Continue');
        await _tap(tester, 'Next round');
      }
      await _tap(tester, 'Done');
      expect(tester.takeException(), isNull);
    });
  }, skip: !gmRedesign);

  test(
    'The old days: a second board left unfinished keeps its region',
    () async {
      SharedPreferences.setMockInitialValues({});
      final theme = momentsOldDaysThemes.first;
      final key = theme.id;
      for (final region in MomentsOldDaysRegion.values) {
        await const GentleSessionStore().save(
          momentsSecondRoundKey(key),
          GentleSession.fromBoard(
            GentleBoard([
              for (final p in theme.oldDaysPictures![region]!.take(2)) p.id,
            ]),
          ),
        );
        expect(
          await nextOldDaysRegion(
            MomentsOldDaysPlaces.mix,
            theme: theme,
            sessionKey: key,
          ),
          region,
        );
      }
    },
  );
}
