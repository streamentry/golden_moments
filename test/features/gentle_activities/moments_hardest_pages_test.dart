import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_family_photos_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_hardest_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_photos_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/features/today/data/today_notes.dart';
import 'package:golden_moments/features/today/presentation/today_words.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const String _key = TodayNotesStore.storageKey;
final DateTime _now = DateTime(2026, 12, 19, 16);

/// A real store whose writes can be made to fail.
class _Store extends TodayNotesStore {
  new();

  bool fails = false;
  int puts = 0;

  @override
  Future<bool> put(TodayNote note) async {
    puts++;
    return !fails && await super.put(note);
  }

  @override
  Future<bool> remove(String id) async => !fails && await super.remove(id);

  @override
  Future<bool> clear() async => !fails && await super.clear();
}

/// A store that answers only when told to.
class _SlowStore extends TodayNotesStore {
  new();

  final Completer<SavedNotes> answer = Completer();

  @override
  Future<SavedNotes> read() => answer.future;
}

Future<List<TodayNote>> _saved() async =>
    (await const TodayNotesStore().read()).notes;

Map<String, dynamic> _json(
  String id,
  String day, {
  String situation = 'goHome',
  String text = '',
}) => TodayNote(
  id: id,
  day: day,
  situation: Situation.values.byName(situation),
  outcome: Outcome.helped,
  text: text,
).toJson();

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> openMoment(
    WidgetTester tester, {
    Situation situation = Situation.goHome,
    TodayNotesStore store = const TodayNotesStore(),
    Future<Directory> Function()? photos,
    ShareNotes? share,
    Size size = const Size(390, 2400),
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) => pumpCarer(
    tester,
    MomentsSituationPage(
      situation: situation,
      store: store,
      photoDirectory: photos ?? () async => Directory('/nowhere/photos'),
      share: share ?? (_, _) async {},
      clock: () => _now,
    ),
    size: size,
    textScale: textScale,
    locale: locale,
  );

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  group('What is hardest today', () {
    testWidgets('lists every moment and always the notes', (tester) async {
      await pumpCarer(
        tester,
        MomentsHardestPage(clock: () => _now),
        size: const Size(390, 1400),
      );
      expect(find.byType(MomentsCarerRow), findsNWidgets(9));
      final row = tester.widget<MomentsCarerRow>(
        find.widgetWithText(MomentsCarerRow, 'Your notes'),
      );
      expect(row.value, isNull);
    });

    testWidgets('counts the notes, again after one was saved', (tester) async {
      await pumpCarer(
        tester,
        MomentsHardestPage(clock: () => _now),
        size: const Size(390, 2400),
      );
      await tap(tester, 'They keep asking to go home');
      await tap(tester, 'That helped');
      await tester.tap(find.text('What is hardest today?').first);
      await tester.pumpAndSettle();
      final row = tester.widget<MomentsCarerRow>(
        find.widgetWithText(MomentsCarerRow, 'Your notes'),
      );
      expect(row.value, '1');
    });
  });

  group('A moment', () {
    testWidgets('nothing is saved until an outcome is tapped', (tester) async {
      await openMoment(tester);
      await tester.enterText(find.byType(TextField), 'Tea');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(await _saved(), isEmpty);
    });

    testWidgets('another outcome changes the same note', (tester) async {
      await openMoment(tester);
      await tester.enterText(find.byType(TextField), 'Tea');
      await tap(tester, 'That helped');
      expect(find.text('Saved in Your notes.'), findsOneWidget);
      await tap(tester, 'Not really');
      final [note] = await _saved();
      expect(note.outcome, isNot(Outcome.helped));
      expect(note.text, 'Tea');
      expect(note.day, '2026-12-19');
    });

    testWidgets('words written after it are kept on leaving', (tester) async {
      await openMoment(tester);
      await tap(tester, 'That helped');
      await tester.enterText(find.byType(TextField), 'A walk');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      final [note] = await _saved();
      expect(note.text, 'A walk');
    });

    testWidgets('opened again it is another note', (tester) async {
      await openMoment(tester);
      await tap(tester, 'That helped');
      await tester.pumpWidget(const SizedBox());
      await pumpCarer(
        tester,
        MomentsSituationPage(
          situation: Situation.goHome,
          clock: () => _now.add(const Duration(hours: 1)),
        ),
        size: const Size(390, 2400),
      );
      await tap(tester, 'That helped');
      expect(await _saved(), hasLength(2));
    });

    testWidgets('a note that was not saved can be shared and tried again', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        _key: jsonEncode([_json('old', '2026-12-17', text: 'Earlier')]),
      });
      final store = _Store()..fails = true;
      String? shared;
      await openMoment(
        tester,
        store: store,
        share: (text, _) async => shared = text,
      );
      await tester.enterText(find.byType(TextField), 'Tea');
      await tap(tester, 'That helped');
      expect(find.text('Saved in Your notes.'), findsNothing);
      expect(await _saved(), hasLength(1));

      await tap(tester, 'Share notes for an appointment');
      expect(shared, contains('Earlier'));
      expect(shared, contains('Tea'));

      store.fails = false;
      await tap(tester, 'Try again');
      expect(find.text('Saved in Your notes.'), findsOneWidget);
      expect(await _saved(), hasLength(2));
    });

    testWidgets('unreadable notes lock writing, not the help', (tester) async {
      SharedPreferences.setMockInitialValues({_key: '{'});
      final store = _Store();
      await openMoment(tester, store: store);
      expect(
        find.text('Your notes could not be read on this device.'),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      await tester.tap(find.text('That helped'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(store.puts, 0);
      expect(find.text('Try one of these'), findsOneWidget);
      expect(find.text('Look together'), findsOneWidget);

      SharedPreferences.setMockInitialValues({});
      await tap(tester, 'Try again');
      await tap(tester, 'That helped');
      expect(await _saved(), hasLength(1));
    });

    testWidgets('each moment offers its activity by its Home name', (
      tester,
    ) async {
      const names = {
        Situation.goHome: 'Look together',
        Situation.sameQuestion: 'Picture pairs',
        Situation.hardToTalk: 'Look together',
        Situation.nothingToDo: 'Picture pairs',
      };
      for (final MapEntry(key: situation, value: name) in names.entries) {
        await tester.pumpWidget(const SizedBox());
        await openMoment(tester, situation: situation);
        expect(find.widgetWithText(MomentsCarerButton, name), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
      await openMoment(tester, situation: Situation.wornOut);
      expect(find.text('One gentle activity'), findsNothing);
      expect(find.textContaining('1-800-272-3900'), findsOneWidget);
      expect(find.textContaining('1-800-677-1116'), findsOneWidget);
    });

    testWidgets('coming back from the activity keeps the words', (
      tester,
    ) async {
      await openMoment(tester);
      await tester.enterText(find.byType(TextField), 'Tea');
      await tester.tap(find.text('Look together'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final picker = tester.widget<MomentsThemePickerPage>(
        find.byType(MomentsThemePickerPage),
      );
      expect(picker.activity, MomentsThemeActivity.lookTogether);
      picker.onDone!();
      await tester.pumpAndSettle();
      expect(find.text('Tea'), findsOneWidget);
    });
  });

  group('A visit', () {
    Future<Directory> folder(
      WidgetTester tester, {
      int photos = 0,
      bool hidden = false,
      bool broken = false,
    }) async {
      late Directory made;
      await tester.runAsync(() async {
        made = await Directory.systemTemp.createTemp('visit');
        final ids = [for (var i = 0; i < photos; i++) '$i' * 64];
        for (final id in ids) {
          await File('${made.path}/$id.png').writeAsBytes([1]);
        }
        if (photos > 0 || broken) {
          await File('${made.path}/collection.json').writeAsString(
            broken ? '{' : jsonEncode({'version': 1, 'photos': ids}),
          );
        }
        await File('${made.path}/annotations.json').writeAsString(
          jsonEncode({
            'version': 1,
            'photos': {
              if (hidden)
                for (final id in ids) id: {'hidden': true},
            },
          }),
        );
      });
      addTearDown(() => made.delete(recursive: true));
      return made;
    }

    Future<void> open(WidgetTester tester, Directory photos) async {
      await openMoment(
        tester,
        situation: Situation.visit,
        photos: () async => photos,
      );
      for (var i = 0; i < 60; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
      }
    }

    Future<void> press(WidgetTester tester, String label) async {
      await tester.tap(find.widgetWithText(MomentsCarerButton, label));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('without photos leads to adding some', (tester) async {
      await open(tester, await folder(tester));
      expect(find.textContaining('no family photos yet'), findsOneWidget);
      await press(tester, 'Add family photos');
      final page = tester.widget<MomentsPhotosPage>(
        find.byType(MomentsPhotosPage),
      );
      expect(page.backLabel, 'A visit or call is coming up');
    });

    testWidgets('with every photo hidden leads to choosing', (tester) async {
      await open(tester, await folder(tester, photos: 2, hidden: true));
      expect(find.textContaining('are hidden'), findsOneWidget);
      await press(tester, 'Choose photos to show');
      expect(find.byType(MomentsPhotosPage), findsOneWidget);
    });

    testWidgets('with photos opens them', (tester) async {
      await open(tester, await folder(tester, photos: 2));
      await press(tester, 'Family photos');
      expect(find.byType(MomentsFamilyPhotosView), findsOneWidget);
    });

    testWidgets('unreadable photos are never called none', (tester) async {
      await open(tester, await folder(tester, broken: true));
      expect(find.textContaining('no family photos yet'), findsNothing);
      await press(tester, 'Family photos');
      expect(find.byType(MomentsPhotosPage), findsOneWidget);
    });
  });

  group('Your notes', () {
    Future<void> open(
      WidgetTester tester, {
      TodayNotesStore store = const TodayNotesStore(),
      ShareNotes? share,
      Size size = const Size(390, 1600),
      double textScale = 1,
      Locale locale = const Locale('en'),
    }) => pumpCarer(
      tester,
      MomentsNotesPage(
        store: store,
        share: share ?? (_, _) async {},
        clock: () => _now,
      ),
      size: size,
      textScale: textScale,
      locale: locale,
    );

    void three() => SharedPreferences.setMockInitialValues({
      _key: jsonEncode([
        _json('a', '2026-12-19', text: 'Tea and the old photo album.'),
        _json('b', '2026-12-19', situation: 'lateDay'),
        _json('c', '2026-12-17', situation: 'wornOut'),
      ]),
    });

    testWidgets('are grouped by day', (tester) async {
      three();
      await open(tester);
      expect(find.text('Saturday, December 19'), findsOneWidget);
      expect(find.text('Thursday, December 17'), findsOneWidget);
      expect(
        find.text('That helped · Tea and the old photo album.'),
        findsOneWidget,
      );
      expect(find.byType(MomentsNoteRow), findsNWidgets(3));
    });

    testWidgets('while they are read nothing says there are none', (
      tester,
    ) async {
      final store = _SlowStore();
      await open(tester, store: store);
      expect(find.textContaining('Nothing yet'), findsNothing);
      store.answer.complete(const SavedNotes.empty());
      await tester.pumpAndSettle();
      expect(find.textContaining('Nothing yet'), findsOneWidget);
      expect(find.text('Share notes for an appointment'), findsNothing);
    });

    testWidgets('one is removed only after the question', (tester) async {
      three();
      await open(tester);
      await tester.tap(find.text('Remove').first);
      await tester.pumpAndSettle();
      await tap(tester, 'Cancel');
      expect(await _saved(), hasLength(3));
      await tester.tap(find.text('Remove').first);
      await tester.pumpAndSettle();
      await tap(tester, 'Remove note');
      expect([for (final note in await _saved()) note.id], ['b', 'c']);
      expect(find.byType(MomentsNoteRow), findsNWidgets(2));
    });

    testWidgets('a removal that failed keeps the note and says so', (
      tester,
    ) async {
      three();
      await open(tester, store: _Store()..fails = true);
      await tester.tap(find.text('Remove').first);
      await tester.pumpAndSettle();
      await tap(tester, 'Remove note');
      expect(
        find.text('Could not remove this note. Nothing has changed.'),
        findsOneWidget,
      );
      expect(find.byType(MomentsNoteRow), findsNWidgets(3));
    });

    testWidgets('unreadable ones stay until the carer clears them', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({_key: '{'});
      final store = _Store()..fails = true;
      await open(tester, store: store);
      expect(find.textContaining('Nothing has been deleted'), findsOneWidget);
      expect(find.textContaining('Nothing yet'), findsNothing);
      await tap(tester, 'Clear all notes');
      await tap(tester, 'Clear all notes');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(_key), '{');
      expect(find.textContaining('could not be cleared'), findsOneWidget);
      store.fails = false;
      await tap(tester, 'Clear all notes');
      await tap(tester, 'Clear all notes');
      expect(prefs.getString(_key), isNull);
      expect(find.textContaining('Nothing yet'), findsOneWidget);
    });

    testWidgets('are shared as text under what they are', (tester) async {
      three();
      String? shared;
      await open(tester, share: (text, _) async => shared = text);
      await tap(tester, 'Share notes for an appointment');
      expect(shared, contains('Written by a family member.'));
      expect(shared, contains('December 17, 2026'));
      expect(shared, contains('Tea and the old photo album.'));
    });

    testWidgets('fit every screen, large text and right to left', (
      tester,
    ) async {
      three();
      for (final size in carerSizes) {
        for (final scale in [1.0, 2.0]) {
          for (final code in ['en', 'de', 'ar']) {
            await tester.pumpWidget(const SizedBox());
            await open(
              tester,
              size: size,
              textScale: scale,
              locale: Locale(code),
            );
            expect(tester.takeException(), isNull, reason: '$size $scale');
            await tester.pumpWidget(const SizedBox());
            await openMoment(
              tester,
              size: size,
              textScale: scale,
              locale: Locale(code),
            );
            expect(tester.takeException(), isNull, reason: '$size $scale');
          }
        }
      }
    });
  });
}
