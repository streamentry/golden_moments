import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/photo_annotations.dart';
import 'package:golden_moments/features/gentle_activities/data/support_level.dart';
import 'package:golden_moments/features/gentle_activities/models/gentle_board.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

/// Family photos in Picture pairs. Storage is the real one in a temporary
/// folder; the photos are plain colours.
late Directory _folder;

Future<Uint8List> _png(int shade) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(
    Color.fromARGB(255, shade * 7 % 256, shade * 31 % 256, 90),
    BlendMode.src,
  );
  final image = await recorder.endRecording().toImage(20, 30);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// [count] photos, each with a person's name and a description.
Future<List<String>> _save(
  WidgetTester tester,
  int count, {
  Set<int> hidden = const {},
}) async => (await tester.runAsync(() async {
  final ids = await FamilyPhotoStore(_folder)
      .add([for (var i = 0; i < count; i++) await _png(i)]);
  final notes = PhotoAnnotationStore(_folder);
  for (final (i, id) in ids.indexed) {
    await notes.update(
      id,
      PhotoAnnotation(
        caption: 'Grandma Rose $i',
        description: 'Rose at the lake',
        hidden: hidden.contains(i),
      ),
    );
  }
  return ids;
}))!;

/// Hides or shows [id] straight in the file: once the app has used the store,
/// its queue would wait for a frame that is waiting for it.
void _setHidden(String id, {required bool hidden}) {
  final file = File('${_folder.path}/annotations.json');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final note = (json['photos'] as Map<String, dynamic>)[id]! as Map;
  note['hidden'] = hidden;
  file.writeAsStringSync(jsonEncode(json));
}

Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 500 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 4)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
  expect(done(), isTrue, reason: 'gave up waiting');
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Lets files be read and drawn, without waiting for anything in particular.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 4)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
}

Future<void> _list(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  await pumpCarer(
    tester,
    MomentsThemePickerPage(
      activity: MomentsThemeActivity.picturePairs,
      photoDirectory: () async => _folder,
      clock: () => DateTime(2026, 12, 25),
    ),
    size: size,
  );
  await _until(tester, () => find.text('Animals').evaluate().isNotEmpty);
  await _settle(tester);
}

final Finder _tiles = find.byType(MomentsPictureTile);

List<MomentsPictureTile> _board(WidgetTester tester) =>
    tester.widgetList<MomentsPictureTile>(_tiles).toList();

Future<void> _open(
  WidgetTester tester, {
  int pairs = 2,
  bool up = true,
  Size size = const Size(390, 844),
}) async {
  await const GentlePreferencesStore().save(
    GentlePreferences(pairs: pairs, keepVisible: up),
  );
  await _list(tester, size: size);
  await tester.tap(find.text('Family photos'));
  await _until(tester, () => _tiles.evaluate().isNotEmpty);
  await _settle(tester);
}

/// From a finished board on to the end, playing the second board too.
Future<void> _toEnd(WidgetTester tester) async {
  await _tapOn(tester, 'Continue');
  _expectNoNames();
  await _tapOn(tester, 'Next round');
  // A face-down board shows its pictures first.
  await tester.pump(const Duration(seconds: 3));
  await _settle(tester);
  await _finish(tester);
  await _tapOn(tester, 'Continue');
  await _tapOn(tester, 'Next round');
  _expectNoNames();
  await _tapOn(tester, 'Done');
}

Future<void> _tapOn(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).first);
  await _settle(tester);
  await tester.tap(find.text(label).hitTestable());
  await _settle(tester);
}

Future<void> _pair(WidgetTester tester, String label) async {
  final labels = [for (final t in _board(tester)) t.label];
  await tester.tap(_tiles.at(labels.indexOf(label)));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(_tiles.at(labels.lastIndexOf(label)));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _finish(WidgetTester tester) async {
  for (final label in {
    for (final t in _board(tester))
      if (t.state != MomentsTileState.matched) t.label,
  }) {
    await _pair(tester, label);
  }
}

/// Nothing written or spoken gives away what the carer wrote.
void _expectNoNames() {
  expect(find.textContaining('Rose', skipOffstage: false), findsNothing);
  expect(find.bySemanticsLabel(RegExp('Rose|Grandma')), findsNothing);
}

Map<String, List<int>> _files() => {
  for (final f in _folder.listSync().whereType<File>())
    f.uri.pathSegments.last: f.readAsBytesSync(),
};

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _folder = Directory.systemTemp.createTempSync('golden-pairs-');
  });
  tearDown(() => _folder.deleteSync(recursive: true));

  test('sizes with 1, 2, 3, 8 and many photos', () {
    int tiles(int photos, {required int wanted, required bool tablet}) =>
        2 * momentsPairsFor(wanted, tablet: tablet, available: photos);
    for (final tablet in [false, true]) {
      expect(tiles(1, wanted: 8, tablet: tablet), 0);
      expect(tiles(2, wanted: 8, tablet: tablet), 4);
      expect(tiles(3, wanted: 8, tablet: tablet), 6);
      expect(tiles(8, wanted: 8, tablet: tablet), 16);
      expect(tiles(24, wanted: 2, tablet: tablet), 4);
      expect(tiles(24, wanted: 12, tablet: tablet), tablet ? 24 : 16);
    }
  });

  group('a picture set aside', () {
    test('joins the found ones and leaves the rest as it was', () {
      final board = GentleBoard(['a', 'b', 'c'])..tap(0);
      final gone = board.cards.first;
      expect(board.setAside(gone), isTrue);
      expect(board.selectedIndices, isEmpty);
      expect(board.matchedIndices, hasLength(2));
      expect(board.setAside(gone), isFalse);
      expect(board.setAside('unknown'), isFalse);
      final restored = GentleBoard.tryRestore(
        cards: board.cards,
        matched: board.matchedIndices,
        selected: board.selectedIndices,
      );
      expect(restored, isNotNull);
      for (final id in {...board.cards}..remove(gone)) {
        board
          ..tap(board.cards.indexOf(id))
          ..tap(board.cards.lastIndexOf(id));
      }
      expect(board.complete, isTrue);
    });
  });

  testWidgets('the tile needs two photos that are shown', (tester) async {
    final ids = await _save(tester, 3, hidden: {0, 2});
    await _list(tester);
    expect(find.text('Family photos'), findsNothing);
    _setHidden(ids.first, hidden: false);
    await tester.pumpWidget(const SizedBox());
    await _list(tester);
    expect(find.text('Family photos'), findsOneWidget);
    // The fourth card, after Food.
    expect(
      tester.getCenter(find.text('Family photos')).dy,
      closeTo(tester.getCenter(find.text('Food')).dy, 1),
    );
    _expectNoNames();
  });

  // The Moments board needs --dart-define=GM_REDESIGN=true.
  group('playing', () {
    for (final (photos, wanted, size, tiles) in const [
      (2, 8, Size(390, 844), 4),
      (3, 8, Size(390, 844), 6),
      (3, 8, Size(834, 1210), 6),
      (8, 8, Size(390, 844), 16),
      (24, 12, Size(390, 844), 16),
      (24, 12, Size(1210, 834), 24),
    ]) {
      testWidgets('$photos photos, ${wanted * 2} wanted at $size: $tiles tiles '
          'and no names', (tester) async {
        final semantics = tester.ensureSemantics();
        await _save(tester, photos);
        final before = _files();
        await _open(tester, pairs: wanted, size: size);
        expect(_tiles, findsNWidgets(tiles));
        for (final tile in _board(tester)) {
          expect(tile.nameRoom, isNull);
          expect(tile.fit, BoxFit.cover);
          expect(tile.semanticsLabel, matches(r'^Family photo \d+, tile \d+$'));
        }
        expect(
          {for (final t in _board(tester)) t.semanticsLabel},
          hasLength(tiles),
          reason: 'every tile is told apart',
        );
        _expectNoNames();
        await _finish(tester);
        expect(find.text('All pairs together.'), findsOneWidget);
        _expectNoNames();
        await _toEnd(tester);
        expect(
          find.text('The family photos are together again.'),
          findsOneWidget,
        );
        expect(find.byType(MomentsPhotoArea), findsOneWidget);
        _expectNoNames();
        expect((await const GentlePreferencesStore().load()).pairs, wanted);
        expect(_files(), before, reason: 'photos and notes are only read');
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }

    testWidgets('a finished game is a day of Picture pairs', (tester) async {
      await _save(tester, 2);
      await _open(tester);
      await _finish(tester);
      await _settle(tester);
      final prefs = await SharedPreferences.getInstance();
      String saved() =>
          [for (final k in prefs.getKeys()) '${prefs.get(k)}'].join();
      expect(saved(), isNot(contains(MomentActivity.picturePairs.id)));
      await _toEnd(tester);
      expect(saved(), contains(MomentActivity.picturePairs.id));
      expect(saved(), isNot(contains('Rose')));
    });

    testWidgets('hidden photos are never on the board', (tester) async {
      final ids = await _save(tester, 6, hidden: {1, 4});
      await _open(tester, pairs: 8);
      expect(_tiles, findsNWidgets(8));
      final shown = {
        for (final t in _board(tester))
          ((t.image! as ResizeImage).imageProvider as FileImage).file.path,
      };
      expect(shown.any((p) => p.contains(ids[1]) || p.contains(ids[4])), false);
    });

    testWidgets('a photo that cannot be read is left out from the start', (
      tester,
    ) async {
      final ids = await _save(tester, 3);
      File('${_folder.path}/${ids[1]}.png').writeAsStringSync('not a picture');
      await _open(tester, pairs: 3);
      expect(_tiles, findsNWidgets(4));
      expect(
        {for (final t in _board(tester)) t.label},
        {'Family photo 1', 'Family photo 3'},
      );
    });

    testWidgets('a photo gone in mid-round: the rest is played to the end', (
      tester,
    ) async {
      final ids = await _save(tester, 3);
      await _open(tester, pairs: 3, up: false);
      await tester.pump(const Duration(seconds: 3));
      await _settle(tester);
      await _pair(tester, 'Family photo 1');
      File('${_folder.path}/${ids[1]}.png').deleteSync();
      imageCache
        ..clear()
        ..clearLiveImages();
      final gone = _board(tester)
          .indexWhere((t) => t.label == 'Family photo 2');
      await tester.tap(_tiles.at(gone));
      await _settle(tester);
      expect(
        [
          for (final t in _board(tester))
            if (t.state == MomentsTileState.matched) t.label,
        ]..sort(),
        [
          'Family photo 1',
          'Family photo 1',
          'Family photo 2',
          'Family photo 2',
        ],
      );
      await _pair(tester, 'Family photo 3');
      expect(find.text('All pairs together.'), findsOneWidget);
      await _toEnd(tester);
      expect(
        find.text('The family photos are together again.'),
        findsOneWidget,
      );
      // Two are left, so Play again is a board of four.
      await tester.tap(find.text('Play again'));
      await _until(tester, () => _tiles.evaluate().isNotEmpty);
      expect(_tiles, findsNWidgets(4));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Play again leaves out a photo hidden since, and closes when '
        'fewer than two are left', (tester) async {
      final ids = await _save(tester, 3);
      await _open(tester, pairs: 3);
      await _finish(tester);
      _setHidden(ids[0], hidden: true);
      await _toEnd(tester);
      await tester.tap(find.text('Play again'));
      await _until(tester, () => _tiles.evaluate().length == 4);
      expect(
        {for (final t in _board(tester)) t.label},
        {'Family photo 2', 'Family photo 3'},
      );
      await _finish(tester);
      _setHidden(ids[1], hidden: true);
      await _toEnd(tester);
      await tester.tap(find.text('Play again'));
      await _until(tester, () => find.text('Animals').evaluate().isNotEmpty);
      await _settle(tester);
      expect(find.text('Family photos'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }, skip: !gmRedesign);
}
