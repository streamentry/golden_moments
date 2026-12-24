import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/family_album.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/photo_annotations.dart';
import 'package:golden_moments/features/gentle_activities/data/photo_importer.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_family_photos_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_photos_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

/// Replaces only the system picker and the decoder; storage is the real one
/// in a temporary folder.
class _Importer extends PhotoImporter {
  new({this.chosen = const [], this.lost = const [], this.fails = false});

  final List<Uint8List> chosen;
  final List<Uint8List> lost;
  final bool fails;

  @override
  Future<List<XFile>> choose(int remaining) async {
    if (fails) throw const FormatException('Too large.');
    return [for (final bytes in chosen) XFile.fromData(bytes)];
  }

  @override
  Future<List<XFile>> recover() async => [
    for (final bytes in lost) XFile.fromData(bytes),
  ];

  @override
  Future<Uint8List> normalize(XFile file) => file.readAsBytes();
}

/// A plain picture; each [shade] gives another file.
Future<Uint8List> _png(int shade, {int width = 30, int height = 20}) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(
    // A made-up picture, not a colour of the app.
    Color.fromARGB(255, shade * 7 % 256, shade * 31 % 256, 90),
    BlendMode.src,
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

late Directory _folder;
Future<Directory> _directory() async => _folder;

Future<List<String>> _save(WidgetTester tester, int count) async =>
    (await tester.runAsync(() async {
      final photos = [for (var i = 0; i < count; i++) await _png(i)];
      return await FamilyPhotoStore(_folder).add(photos);
    }))!;

/// The details of [id] as they are on the disk. Read straight from the file:
/// the store's queue would wait for a frame that is waiting for it.
PhotoAnnotation? _saved(String id) {
  final file = File('${_folder.path}/annotations.json');
  if (!file.existsSync()) return null;
  final photos = (jsonDecode(file.readAsStringSync()) as Map)['photos'] as Map;
  final note = photos[id] as Map?;
  if (note == null) return null;
  return PhotoAnnotation(
    caption: note['caption'] as String? ?? '',
    description: note['description'] as String? ?? '',
    favorite: note['favorite'] as bool? ?? false,
    hidden: note['hidden'] as bool? ?? false,
  );
}

Future<void> _note(WidgetTester tester, String id, PhotoAnnotation note) =>
    tester.runAsync(() => PhotoAnnotationStore(_folder).update(id, note));

/// Real files need real time, and every step resumes on a frame.
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 1500 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 4)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
  expect(done(), isTrue, reason: 'gave up waiting');
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

bool _shows(String text) => find.text(text).evaluate().isNotEmpty;

Future<void> _tap(WidgetTester tester, String text, {String? then}) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pump();
  await tester.tap(find.text(text).last);
  await tester.pump();
  if (then != null) {
    await _until(tester, () => _shows(then));
    return;
  }
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Hide this picture is inside Look closer.
Future<void> _hide(WidgetTester tester, {String? then}) async {
  final semantics = tester.ensureSemantics();
  await tester.tap(find.bySemanticsLabel('Look closer'));
  await _until(tester, () => _shows('Hide this picture'));
  semantics.dispose();
  await _tap(tester, 'Hide this picture', then: then);
}

/// A page above another, so Back and the end have somewhere to go.
Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  required String until,
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
}) async {
  await pumpCarer(
    tester,
    Builder(
      builder: (context) => TextButton(
        onPressed: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => page)),
        child: const Text('open'),
      ),
    ),
    size: size,
    textScale: textScale,
    locale: locale,
  );
  await tester.tap(find.text('open'));
  await _until(tester, () => _shows(until));
}

Future<void> _photosPage(
  WidgetTester tester, {
  required String until,
  PhotoImporter? importer,
  VoidCallback? onChanged,
}) => _pump(
  tester,
  MomentsPhotosPage(
    directory: _directory,
    importer: importer ?? _Importer(),
    onChanged: onChanged,
  ),
  until: until,
);

MomentsCarerSwitch _switch(WidgetTester tester, String title) =>
    tester.widget<MomentsCarerSwitch>(
      find.descendant(
        of: find.widgetWithText(MomentsCarerSwitchRow, title),
        matching: find.byType(MomentsCarerSwitch),
      ),
    );

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _folder = Directory.systemTemp.createTempSync('golden-photos-');
  });
  tearDown(() => _folder.deleteSync(recursive: true));

  group('data', () {
    test('photos hidden by the old version stay hidden', () async {
      const fixture = 'test/fixtures/installed_v1/family_photos_v1';
      for (final file in Directory(fixture).listSync().whereType<File>()) {
        file.copySync('${_folder.path}/${file.uri.pathSegments.last}');
      }
      final all = await FamilyPhotoStore(_folder).load();
      final shown = await shownFamilyPhotos(_folder);
      expect(all, hasLength(3));
      expect(shown.map((p) => p.id), [all[0], all[2]]);
      expect(shown.first.note.favorite, isTrue);
      expect(shown.last.number, 3, reason: 'the number is its place');
    });

    test('a missing folder is no photos and is not created', () async {
      final none = Directory('${_folder.path}/none');
      expect(await shownFamilyPhotos(none), isEmpty);
      expect(none.existsSync(), isFalse);
    });

    test('a damaged list is an error, never an empty collection', () {
      File('${_folder.path}/collection.json').writeAsStringSync('{');
      expect(shownFamilyPhotos(_folder), throwsA(isA<UnreadablePhotoList>()));
    });

    test('changing one detail keeps the others', () async {
      final [id] = await FamilyPhotoStore(_folder).add([
        await File(
          'test/fixtures/installed_v1/family_photos_v1/'
          '178e5d438afd312e9274a4ebcd538eef1e97500c43bfe5001f5f4a1cdbe68054'
          '.png',
        ).readAsBytes(),
      ]);
      final store = PhotoAnnotationStore(_folder);
      await store.update(
        id,
        const PhotoAnnotation(description: 'A lake', hidden: true),
      );
      await store.change(id, (note) => note.copyWith(caption: 'Lake'));
      final saved = (await store.load())[id]!;
      expect(saved.caption, 'Lake');
      expect(saved.description, 'A lake');
      expect(saved.hidden, isTrue);
    });
  });

  group('Your family photos', () {
    testWidgets('chosen photos are added and counted', (tester) async {
      final chosen = await tester.runAsync(
        () async => [await _png(1), await _png(2)],
      );
      var changes = 0;
      await _photosPage(
        tester,
        until: 'Choose photos',
        importer: _Importer(chosen: chosen!),
        onChanged: () => changes++,
      );
      expect(find.text('Remove all photo copies'), findsNothing);
      await _tap(tester, 'Choose photos', then: '2 of 24 photos');
      expect(find.text('Family photo 2'), findsOneWidget);
      expect(changes, 1);
    });

    testWidgets('photos that cannot be added change nothing', (tester) async {
      await _save(tester, 1);
      await _photosPage(
        tester,
        until: '1 of 24 photos',
        importer: _Importer(fails: true),
      );
      await _tap(tester, 'Choose photos');
      await _until(
        tester,
        () => find.textContaining('Could not add').evaluate().isNotEmpty,
      );
      expect(find.text('Family photo 1'), findsOneWidget);
    });

    testWidgets('a full collection says how to make room', (tester) async {
      await _save(tester, FamilyPhotoStore.maxPhotos);
      await _photosPage(tester, until: '24 of 24 photos');
      expect(find.text('Choose photos'), findsNothing);
      expect(find.textContaining('The collection is full.'), findsOneWidget);
    });

    testWidgets('photos the system hands back are asked about first', (
      tester,
    ) async {
      final lost = await tester.runAsync(() async => [await _png(5)]);
      await _photosPage(
        tester,
        until: 'Finish adding photos?',
        importer: _Importer(lost: lost!),
      );
      expect(find.text('Choose photos'), findsNothing);
      await _tap(tester, 'Add the photos', then: '1 of 24 photos');
      expect(find.text('Choose photos'), findsOneWidget);
    });

    testWidgets('the heart is saved and leaves the order alone', (
      tester,
    ) async {
      final ids = await _save(tester, 2);
      await _photosPage(tester, until: '2 of 24 photos');
      final semantics = tester.ensureSemantics();
      await tester.tap(find.bySemanticsLabel('Favorite, Family photo 2'));
      await tester.pump();
      await _until(tester, () => _saved(ids[1])?.favorite ?? false);
      expect(
        tester.getTopLeft(find.text('Family photo 1')).dx,
        lessThan(tester.getTopLeft(find.text('Family photo 2')).dx),
      );
      semantics.dispose();
    });

    testWidgets('options are saved as they change', (tester) async {
      final [id] = await _save(tester, 1);
      await _note(
        tester,
        id,
        const PhotoAnnotation(description: 'A lake', favorite: true),
      );
      await _photosPage(tester, until: '1 of 24 photos');
      await _tap(tester, 'Family photo 1');
      await tester.enterText(find.byType(TextField).first, 'Lake');
      await tester.enterText(find.byType(TextField).first, 'Lake day');
      await tester.ensureVisible(find.text('Show in activities'));
      await tester.pump();
      await tester.tap(find.text('Show in activities'));
      await tester.pump();
      expect(_switch(tester, 'Favorite').value, isFalse);
      expect(_switch(tester, 'Favorite').onChanged, isNull);
      await _until(tester, () => _saved(id)?.hidden ?? false);
      final saved = _saved(id);
      expect(saved!.caption, 'Lake day');
      expect(saved.description, 'A lake');
      expect(saved.favorite, isTrue, reason: 'locked but remembered');
      await _tap(tester, 'Your family photos');
      expect(find.text('Lake day'), findsOneWidget);
      expect(find.text('Hidden'), findsOneWidget);
    });

    testWidgets('details of a newer version are never written over', (
      tester,
    ) async {
      final [id] = await _save(tester, 1);
      final file = File('${_folder.path}/annotations.json')
        ..writeAsStringSync('{"version":9,"photos":{}}');
      await _photosPage(tester, until: '1 of 24 photos');
      await _tap(tester, 'Family photo 1');
      await tester.enterText(find.byType(TextField).first, 'Lake');
      await _until(
        tester,
        () => find.textContaining('Could not save these').evaluate().isNotEmpty,
      );
      expect(file.readAsStringSync(), '{"version":9,"photos":{}}');
      expect(find.text('Lake'), findsOneWidget, reason: 'the words stay');

      file.deleteSync();
      await _tap(tester, 'Try again');
      await _until(
        tester,
        () => find.textContaining('Could not save these').evaluate().isEmpty,
      );
      expect(_saved(id)?.caption, 'Lake');
    });

    testWidgets('one copy is removed only after a yes', (tester) async {
      final ids = await _save(tester, 2);
      await _photosPage(tester, until: '2 of 24 photos');
      await _tap(tester, 'Family photo 1');
      await _tap(tester, 'Remove this copy');
      await _tap(tester, 'Cancel');
      expect(find.text('Photo options'), findsOneWidget);
      await _tap(tester, 'Remove this copy');
      await _tap(tester, 'Remove copy', then: 'Photo copy removed.');
      expect(find.text('1 of 24 photos'), findsOneWidget);
      expect(File('${_folder.path}/${ids[0]}.png').existsSync(), isFalse);
      expect(File('${_folder.path}/${ids[1]}.png').existsSync(), isTrue);
    });

    testWidgets('all copies are removed only after a yes', (tester) async {
      await _save(tester, 2);
      await _photosPage(tester, until: '2 of 24 photos');
      await _tap(tester, 'Remove all photo copies');
      await _tap(tester, 'Cancel');
      expect(find.text('2 of 24 photos'), findsOneWidget);
      await _tap(tester, 'Remove all photo copies');
      await tester.tap(find.byType(MomentsCarerButton).last);
      await _until(tester, () => _shows('All photo copies removed.'));
      expect(find.text('Choose photos'), findsOneWidget);
    });

    testWidgets('a damaged list is kept and can be set aside', (tester) async {
      await _save(tester, 2);
      final list = File('${_folder.path}/collection.json')
        ..writeAsStringSync('{');
      await _photosPage(tester, until: 'Show my photos');
      expect(find.text('Choose photos'), findsNothing);
      expect(list.readAsStringSync(), '{');
      await _tap(tester, 'Show my photos');
      await _tap(tester, 'Not now');
      expect(list.readAsStringSync(), '{');
      await _tap(tester, 'Show my photos');
      await _tap(tester, 'Show the photos', then: '2 of 24 photos');
    });

    testWidgets('a list of a newer version is only reported', (tester) async {
      File('${_folder.path}/collection.json')
          .writeAsStringSync('{"version":2,"photos":[]}');
      await _photosPage(tester, until: 'Your family photos');
      await _until(
        tester,
        () => find.textContaining('newer version').evaluate().isNotEmpty,
      );
      expect(find.byType(MomentsCarerButton), findsNothing);
    });
  });

  group('looking together', () {
    MomentsFamilyPhotosView view({VoidCallback? onDone}) =>
        MomentsFamilyPhotosView(directory: _directory, onDone: onDone);

    testWidgets('the tile shows only with a photo to look at', (tester) async {
      const picker = MomentsThemePickerPage(
        activity: MomentsThemeActivity.lookTogether,
        photoDirectory: _directory,
      );
      final ids = await _save(tester, 2);
      await _note(tester, ids[0], const PhotoAnnotation(hidden: true));
      await _pump(tester, picker, until: 'Family photos');
      expect(find.text('1 photo'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await _note(tester, ids[1], const PhotoAnnotation(hidden: true));
      await _pump(tester, picker, until: 'In the garden');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      expect(find.byType(MomentsPhotosTile), findsNothing);
    });

    testWidgets('favorites first; Finish records the day', (tester) async {
      final ids = await _save(tester, 2);
      await _note(
        tester,
        ids[1],
        const PhotoAnnotation(caption: 'Lake', favorite: true),
      );
      var done = 0;
      await _pump(
        tester,
        view(onDone: () => done++),
        until: 'Family photos · 1 of 2',
      );
      expect(find.text('Lake'), findsOneWidget);
      await _tap(tester, 'Next');
      expect(find.text('Family photos · 2 of 2'), findsOneWidget);
      expect(find.text('Lake'), findsNothing);
      await _tap(tester, 'Finish', then: 'That’s all the family photos.');
      final history = await const MomentHistoryStore().load();
      expect(
        history.activityIds.values.single,
        contains(MomentActivity.familyPhotos.id),
      );
      await _tap(tester, 'Done');
      expect(done, 1);
    });

    testWidgets('Hide moves on, Undo brings the photo back', (tester) async {
      final ids = await _save(tester, 2);
      await _note(tester, ids[0], const PhotoAnnotation(caption: 'Lake'));
      await _pump(tester, view(), until: 'Lake');
      await _hide(tester, then: 'Undo');
      expect(find.text('Family photos · 1 of 1'), findsOneWidget);
      expect(_saved(ids[0])!.hidden, isTrue);
      await _tap(tester, 'Undo', then: 'Family photos · 1 of 2');
      final note = _saved(ids[0])!;
      expect(note.hidden, isFalse);
      expect(note.caption, 'Lake');
    });

    testWidgets('hiding the last photo offers a way on', (tester) async {
      await _save(tester, 1);
      await _pump(tester, view(), until: 'Family photos · 1 of 1');
      await _hide(
        tester,
        then: 'There are no pictures to look at here right now.',
      );
      expect(find.text('Look at the included pictures'), findsOneWidget);
      await _tap(tester, 'Undo', then: 'Family photos · 1 of 1');
    });

    testWidgets('a photo that could not be hidden stays', (tester) async {
      await _save(tester, 1);
      await _pump(tester, view(), until: 'Family photos · 1 of 1');
      File('${_folder.path}/annotations.json')
          .writeAsStringSync('{"version":9,"photos":{}}');
      await _hide(tester);
      await _until(
        tester,
        () => find
            .textContaining('Could not hide this picture')
            .evaluate()
            .isNotEmpty,
      );
      expect(find.text('Family photos · 1 of 1'), findsOneWidget);
    });

    testWidgets('Look closer opens whole, grows and returns', (tester) async {
      await _save(tester, 2);
      final semantics = tester.ensureSemantics();
      await _pump(tester, view(), until: 'Family photos · 1 of 2');
      await _tap(tester, 'Next');
      await tester.tap(find.bySemanticsLabel('Look closer'));
      await _until(tester, () => _shows('Make bigger'));
      // The photo itself is read from the disk.
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      final viewer = tester
          .widget<InteractiveViewer>(find.byType(InteractiveViewer))
          .transformationController!;
      expect(viewer.value.getMaxScaleOnAxis(), 1);
      await _tap(tester, 'Make bigger');
      expect(viewer.value.getMaxScaleOnAxis(), greaterThanOrEqualTo(2));
      await _tap(tester, 'Make smaller');
      expect(viewer.value.getMaxScaleOnAxis(), 1);

      // A touch enlarges around itself, never past the photo's edges.
      await tester.tapAt(const Offset(80, 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(viewer.value.getMaxScaleOnAxis(), greaterThanOrEqualTo(2));
      await tester.dragFrom(const Offset(200, 400), const Offset(900, 900));
      await tester.pumpAndSettle();
      final scale = viewer.value.getMaxScaleOnAxis();
      final at = viewer.value.getTranslation();
      // 30 x 20 is 390 x 260 here, with 292 of green above it.
      expect(at.x, moreOrLessEquals(0, epsilon: 1));
      expect(
        at.y + 292 * scale,
        moreOrLessEquals(
          260 * scale <= 844 ? (844 - 260 * scale) / 2 : 0,
          epsilon: 1,
        ),
      );
      await tester.tap(find.bySemanticsLabel('Close'));
      await _until(tester, () => _shows('Family photos · 2 of 2'));
      semantics.dispose();
    });
  });

  for (final size in carerSizes) {
    for (final language in ['de', 'ar']) {
      testWidgets('fits $size at 200% in $language', (tester) async {
        final ids = await _save(tester, 2);
        await _note(tester, ids[0], const PhotoAnnotation(caption: 'Lake'));
        await _pump(
          tester,
          MomentsPhotosPage(directory: _directory, importer: _Importer()),
          until: 'Lake',
          size: size,
          textScale: 2,
          locale: Locale(language),
        );
        await _tap(tester, 'Lake');
        await tester.pumpWidget(const SizedBox());
        await _pump(
          tester,
          const MomentsFamilyPhotosView(directory: _directory),
          until: 'Lake',
          size: size,
          textScale: 2,
          locale: Locale(language),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
