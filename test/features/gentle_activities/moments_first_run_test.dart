import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_home_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_first_run_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/photo_collection_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/today_session_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const _store = MomentsFirstRunStore();

late Directory _photoDir;
var _started = 0;

Widget _gate({bool enabled = true}) => MomentsFirstRunGate(
  enabled: enabled,
  home: const Scaffold(body: Text('player home')),
  onStartPlaying: () => _started++,
  photosPageBuilder: () =>
      PhotoCollectionPage(directoryProvider: () async => _photoDir),
);

Future<void> _pump(
  WidgetTester tester, {
  bool enabled = true,
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
}) => pumpCarer(
  tester,
  _gate(enabled: enabled),
  size: size,
  textScale: textScale,
  locale: locale,
);

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

SemanticsNode _node(WidgetTester tester, String label) =>
    tester.getSemantics(find.bySemanticsLabel(label));

bool _selected(WidgetTester tester, String label) =>
    _node(tester, label).flagsCollection.isSelected == Tristate.isTrue;

/// Taps through to step 2 by skipping step 1.
Future<void> _toStep2(WidgetTester tester) async {
  await _pump(tester);
  await _tap(tester, 'Skip');
}

/// Taps through to step 3 by skipping steps 1 and 2.
Future<void> _toStep3(WidgetTester tester) async {
  await _toStep2(tester);
  await _tap(tester, 'Skip');
}

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() {
    _started = 0;
    SharedPreferences.setMockInitialValues({});
    MomentsFirstRunStore.lastKnownInterests = const [];
    _photoDir = Directory.systemTemp.createTempSync('gm_first_run_photos');
    addTearDown(() => _photoDir.deleteSync(recursive: true));
  });

  group('when it shows', () {
    testWidgets('shows step 1 while the first run is not done', (tester) async {
      await _pump(tester);
      expect(find.text('Who will play with you?'), findsOneWidget);
      expect(find.text('player home'), findsNothing);
    });

    testWidgets('shows Home at once when it is done', (tester) async {
      SharedPreferences.setMockInitialValues({
        'moments_first_run_done_v1': true,
      });
      await _pump(tester);
      expect(find.text('player home'), findsOneWidget);
      expect(find.text('Who will play with you?'), findsNothing);
    });

    testWidgets('is invisible when the redesign is off', (tester) async {
      await _pump(tester, enabled: false);
      expect(find.text('player home'), findsOneWidget);
      expect(find.text('Who will play with you?'), findsNothing);
      // Nothing was read or written.
      expect(await _store.isDone(), isFalse);
    });

    testWidgets('old saved data does not stop it and is not changed', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'moments_today_progress_v1': '{"step":"round2"}',
        'gm.gentle.preferences': '{"pairs":3}',
      });
      await _pump(tester);
      expect(find.text('Who will play with you?'), findsOneWidget);
      await _tap(tester, 'Skip');
      await _tap(tester, 'Skip');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('moments_today_progress_v1'), '{"step":"round2"}');
      expect(prefs.getString('gm.gentle.preferences'), '{"pairs":3}');
    });
  });

  group('step 1: who will play', () {
    testWidgets('shows four cards with a label and a line', (tester) async {
      await _pump(tester);
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      for (final text in [
        'Mum or Dad',
        'Your mother or father',
        'Grandparent',
        'Nan, Grandad, Gran',
        'Husband or wife',
        'Your partner',
        'Someone else',
        'A friend, neighbour or relative',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // The footnote of the hi-fi is not shown: the app does not do that yet.
      expect(find.textContaining('conversation ideas'), findsNothing);
      expect(find.textContaining('We use this'), findsNothing);
    });

    for (final size in const [Size(390, 844), Size(820, 1180)]) {
      testWidgets('the person is never enlarged past the card at $size', (
        tester,
      ) async {
        await _pump(tester, size: size);
        // A picture wider than it is tall would be scaled up by its width
        // and lose the top of the person (their head) to the crop.
        for (final image in tester.widgetList<Image>(find.byType(Image))) {
          final box = tester.getSize(find.byWidget(image));
          expect(box.width, lessThanOrEqualTo(box.height + 0.5));
        }
      });
    }

    testWidgets('each card is one button named by its label and line', (
      tester,
    ) async {
      await _pump(tester);
      final node = _node(tester, 'Mum or Dad, Your mother or father');
      expect(node.label, 'Mum or Dad, Your mother or father');
      expect(node.flagsCollection.isButton, isTrue);
    });

    testWidgets('tapping a card saves the choice and moves to step 2', (
      tester,
    ) async {
      await _pump(tester);
      await _tap(tester, 'Grandparent');
      expect(find.text('What do they enjoy?'), findsOneWidget);
      expect(await _store.loadWhoPlays(), MomentsWhoPlays.grandparent);
      // Choosing alone does not finish the first run.
      expect(await _store.isDone(), isFalse);
    });

    for (final (label, who) in [
      ('Mum or Dad', MomentsWhoPlays.mumDad),
      ('Husband or wife', MomentsWhoPlays.partner),
      ('Someone else', MomentsWhoPlays.someoneElse),
    ]) {
      testWidgets('"$label" saves ${who.value}', (tester) async {
        await _pump(tester);
        await _tap(tester, label);
        expect(await _store.loadWhoPlays(), who);
      });
    }

    testWidgets('Skip moves on without saving anything', (tester) async {
      await _pump(tester);
      await _tap(tester, 'Skip');
      expect(find.text('What do they enjoy?'), findsOneWidget);
      expect(await _store.loadWhoPlays(), isNull);
      expect(await _store.isDone(), isFalse);
    });
  });

  group('step 2: what they enjoy', () {
    testWidgets('shows six tiles, the line and a plain Continue', (
      tester,
    ) async {
      await _toStep2(tester);
      expect(find.text('Step 2 of 3'), findsOneWidget);
      expect(find.text('Choose any. Their themes come first.'), findsOneWidget);
      for (final text in [
        'Animals',
        'Garden',
        'Food, cooking',
        'Cars, travel',
        'Music',
        'Home life',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('Continue'), findsOneWidget);
      expect(find.textContaining('Each day'), findsNothing);
    });

    testWidgets('tiles switch on and off without changing size', (
      tester,
    ) async {
      await _toStep2(tester);
      final tile = find.byKey(const ValueKey('interest-animals'));
      final before = tester.getSize(tile);
      expect(_selected(tester, 'Animals'), isFalse);

      await _tap(tester, 'Animals');
      expect(_selected(tester, 'Animals'), isTrue);
      expect(tester.getSize(tile), before);
      expect(_selected(tester, 'Garden'), isFalse);

      await _tap(tester, 'Animals');
      expect(_selected(tester, 'Animals'), isFalse);
      expect(tester.getSize(tile), before);
    });

    testWidgets('Continue shows how many are chosen', (tester) async {
      await _toStep2(tester);
      await _tap(tester, 'Music');
      expect(find.text('Continue · 1 chosen'), findsOneWidget);
      await _tap(tester, 'Garden');
      expect(find.text('Continue · 2 chosen'), findsOneWidget);
      await _tap(tester, 'Music');
      await _tap(tester, 'Garden');
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('Continue saves the interests in tile order and moves on', (
      tester,
    ) async {
      await _toStep2(tester);
      await _tap(tester, 'Music');
      await _tap(tester, 'Animals');
      await _tap(tester, 'Continue · 2 chosen');
      expect(find.text('Photos and names stay on this device'), findsOneWidget);
      expect(await _store.loadInterests(), ['animals', 'music']);
      expect(await _store.isDone(), isFalse);
    });

    testWidgets('Continue with nothing chosen saves an empty list', (
      tester,
    ) async {
      await _toStep2(tester);
      await _tap(tester, 'Continue');
      expect(find.text('Step 3 of 3'), findsOneWidget);
      expect(await _store.loadInterests(), isEmpty);
    });

    testWidgets('Skip moves on without saving the choice', (tester) async {
      await _toStep2(tester);
      await _tap(tester, 'Music');
      await _tap(tester, 'Skip');
      expect(find.text('Step 3 of 3'), findsOneWidget);
      expect(await _store.loadInterests(), isEmpty);
      expect(await _store.isDone(), isFalse);
    });
  });

  group('step 3: privacy', () {
    testWidgets('shows the three lines and two buttons', (tester) async {
      await _toStep3(tester);
      expect(find.text('Step 3 of 3'), findsOneWidget);
      expect(find.text('Photos and names stay on this device'), findsOneWidget);
      expect(find.text('No account. No uploads. No ads.'), findsOneWidget);
      expect(find.text('Start playing'), findsOneWidget);
      expect(find.text('Add family photos'), findsOneWidget);
      // Device, not a make of phone: true on an iPad too.
      expect(find.textContaining('iPhone'), findsNothing);
    });

    testWidgets('Start playing finishes the first run and hands over', (
      tester,
    ) async {
      await _toStep3(tester);
      expect(_started, 0);
      await _tap(tester, 'Start playing');
      expect(await _store.isDone(), isTrue);
      expect(_started, 1);
      // Home is what is underneath.
      expect(find.text('player home'), findsOneWidget);
    });

    testWidgets('Add family photos opens the photos page and returns here', (
      tester,
    ) async {
      await _toStep3(tester);
      // The photos page shows a spinner while it loads, which never settles,
      // so let the route open and stop there.
      await tester.tap(find.text('Add family photos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(PhotoCollectionPage), findsOneWidget);
      // Opening photos does not finish the first run.
      expect(await _store.isDone(), isFalse);
      expect(_started, 0);

      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Step 3 of 3'), findsOneWidget);
      expect(find.text('Start playing'), findsOneWidget);
    });

    testWidgets('it is not shown again once finished', (tester) async {
      await _toStep3(tester);
      await _tap(tester, 'Start playing');
      await _pump(tester);
      expect(find.text('player home'), findsOneWidget);
      expect(find.text('Who will play with you?'), findsNothing);
    });
  });

  testWidgets('the whole flow works in Vietnamese', (tester) async {
    await _pump(tester, locale: const Locale('vi'));
    expect(find.text('Bước 1 trên 3'), findsOneWidget);
    expect(find.text('Ai sẽ chơi cùng bạn?'), findsOneWidget);
    expect(find.text('Bố hoặc mẹ'), findsOneWidget);
    expect(find.text('Ông, bà nội ngoại'), findsOneWidget);
    await _tap(tester, 'Bố hoặc mẹ');
    expect(find.text('Người ấy thích gì?'), findsOneWidget);
    expect(find.text('Ăn uống, nấu nướng'), findsOneWidget);
    await _tap(tester, 'Vườn');
    expect(find.text('Tiếp tục · đã chọn 1'), findsOneWidget);
    await _tap(tester, 'Tiếp tục · đã chọn 1');
    expect(find.text('Ảnh và tên chỉ nằm trên máy này'), findsOneWidget);
    expect(
      find.text('Không tài khoản. Không tải lên. Không quảng cáo.'),
      findsOneWidget,
    );
    expect(find.text('Bắt đầu chơi'), findsOneWidget);
    expect(find.text('Thêm ảnh gia đình'), findsOneWidget);
  });

  group('layout', () {
    for (final size in carerSizes) {
      for (final scale in [1.0, 2.0]) {
        final name = '${size.width.toInt()}x${size.height.toInt()} at $scale';
        for (final step in [1, 2, 3]) {
          testWidgets('step $step fits at $name', (tester) async {
            await _pump(tester, size: size, textScale: scale);
            if (step > 1) await _tap(tester, 'Skip');
            if (step > 2) await _tap(tester, 'Skip');
            expect(tester.takeException(), isNull);
            expectNoAllCapsText(tester);
            // Every control can be reached by scrolling.
            final scrollable = find.byType(Scrollable);
            expect(scrollable, findsWidgets);
            for (final button in [
              if (step == 1) 'Mum or Dad',
              if (step == 2) 'Continue',
              if (step == 3) 'Start playing',
            ]) {
              final finder = find.text(button);
              await tester.ensureVisible(finder);
              await tester.pump();
              final box = tester.getRect(finder);
              expect(box.height, greaterThan(0));
            }
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    testWidgets('step 2 tiles keep the minimum size at 200% text', (
      tester,
    ) async {
      await _pump(tester, size: const Size(320, 568), textScale: 2);
      await _tap(tester, 'Skip');
      for (final id in ['animals', 'garden', 'kitchen', 'travel']) {
        final size = tester.getSize(find.byKey(ValueKey('interest-$id')));
        expect(size.width, greaterThanOrEqualTo(120), reason: id);
        expect(size.height, greaterThanOrEqualTo(120), reason: id);
      }
    });
  });

  testWidgets('GentleHomePage hands over to the Today session', (tester) async {
    await pumpCarer(tester, const GentleHomePage());
    expect(find.text('Who will play with you?'), findsOneWidget);
    await _tap(tester, 'Skip');
    await _tap(tester, 'Skip');
    await _tap(tester, 'Start playing');
    expect(find.byType(TodaySessionPage), findsOneWidget);
    expect(await _store.isDone(), isTrue);

    // Back goes to the player's Home, not to the first run.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    expect(find.byType(TodaySessionPage), findsNothing);
    expect(find.text('Who will play with you?'), findsNothing);
    expect(find.text('For carers'), findsOneWidget);
  }, skip: !gmRedesign);

  testWidgets('GentleHomePage shows no first run in the default build', (
    tester,
  ) async {
    await pumpCarer(tester, const GentleHomePage());
    expect(find.text('Who will play with you?'), findsNothing);
  }, skip: gmRedesign);
}
