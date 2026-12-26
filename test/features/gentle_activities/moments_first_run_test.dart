import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_home_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_first_run_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_photos_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/today_session_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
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
  photosPageBuilder: () => MomentsPhotosPage(directory: () async => _photoDir),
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

/// The real Home behind the first run. Its picture is decoded in real time;
/// until then Home shows its moving dots, which never settle.
Future<void> _pumpHome(WidgetTester tester) async {
  await pumpCarer(tester, const GentleHomePage());
  await tester.runAsync(() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 20));
    }
  });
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

/// Taps through to step 4 by skipping the ones before it.
Future<void> _toStep4(WidgetTester tester) async {
  await _toStep2(tester);
  await _tap(tester, 'Skip');
  await _tap(tester, 'Skip');
}

Future<void> _toStep4Sized(WidgetTester tester, Size size) async {
  await _pump(tester, size: size);
  await _tap(tester, 'Skip');
  await _tap(tester, 'Skip');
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
      expect(find.text('Step 1 of 4'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      for (final text in [
        'Mum or Dad',
        'Your mother or father',
        'Grandparent',
        'Nan, Grandad, Gran',
        'Husband or wife',
        'Your partner',
        'Someone else',
        'A friend, neighbor or relative',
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

    testWidgets('on a phone a card is 128 tall with the 148 person on the '
        'start side, their feet past the bottom edge', (tester) async {
      await _pump(tester);
      final card = tester.getRect(find.byType(MomentsChoiceCard).first);
      // The card itself, without the 4 pt ledge under it.
      expect(card.height - gmMLedge, closeTo(gmMChoiceMinHeight, 0.5));
      final person = tester.getRect(
        find
            .descendant(
              of: find.byType(MomentsChoiceCard).first,
              matching: find.byType(Image),
            )
            .first,
      );
      expect(person.size, const Size.square(gmMChoiceFigure));
      // Inside the card's 1.5 line, against its start edge.
      expect(person.left, closeTo(card.left + gmMStrokeChoice, 0.5));
      expect(person.bottom, greaterThan(card.bottom));
      // The words start after the person.
      expect(
        tester.getRect(find.text('Mum or Dad')).left,
        greaterThan(person.right),
      );
    });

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

  testWidgets('Skip sits at the page edge and stays put from step 1 to '
      'step 2', (tester) async {
    await _pump(tester);
    final step1 = tester.getRect(find.text('Skip'));
    // Its button ends at the page inset, not part way along the row.
    final button = tester.getRect(
      find.ancestor(of: find.text('Skip'), matching: find.byType(TextButton)),
    );
    expect(button.right, closeTo(390 - gmMSheetInset, 0.5));
    await _tap(tester, 'Mum or Dad');
    expect(find.text('What do they enjoy?'), findsOneWidget);
    expect(tester.getRect(find.text('Skip')), step1);
  });

  testWidgets('moving to step 2 never shows the two steps through each '
      'other', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Mum or Dad'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: gmMDurationTransition ~/ 2));
    // Mid-change step 1 is already gone; only step 2 is fading in.
    final leaving = find.ancestor(
      of: find.text('Who will play with you?'),
      matching: find.byType(FadeTransition),
    );
    if (leaving.evaluate().isNotEmpty) {
      expect(tester.widget<FadeTransition>(leaving.first).opacity.value, 0);
    }
    await tester.pumpAndSettle();
    expect(find.text('Who will play with you?'), findsNothing);
  });

  group('step 2: what they enjoy', () {
    testWidgets('shows six tiles, the line and a plain Continue', (
      tester,
    ) async {
      await _toStep2(tester);
      expect(find.text('Step 2 of 4'), findsOneWidget);
      expect(find.text('Choose any. Their themes come first.'), findsOneWidget);
      for (final text in [
        'Animals',
        'Flowers',
        'Food',
        'Cars and travel',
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
      expect(_selected(tester, 'Flowers'), isFalse);

      await _tap(tester, 'Animals');
      expect(_selected(tester, 'Animals'), isFalse);
      expect(tester.getSize(tile), before);
    });

    testWidgets('Continue shows how many are chosen', (tester) async {
      await _toStep2(tester);
      await _tap(tester, 'Music');
      expect(find.text('Continue · 1 chosen'), findsOneWidget);
      await _tap(tester, 'Flowers');
      expect(find.text('Continue · 2 chosen'), findsOneWidget);
      await _tap(tester, 'Music');
      await _tap(tester, 'Flowers');
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('Continue saves the interests in tile order and moves on', (
      tester,
    ) async {
      await _toStep2(tester);
      await _tap(tester, 'Music');
      await _tap(tester, 'Animals');
      await _tap(tester, 'Continue · 2 chosen');
      expect(find.text('Which pictures do they like?'), findsOneWidget);
      expect(await _store.loadInterests(), ['animals', 'music']);
      expect(await _store.isDone(), isFalse);
    });

    testWidgets('Continue with nothing chosen saves an empty list', (
      tester,
    ) async {
      await _toStep2(tester);
      await _tap(tester, 'Continue');
      expect(find.text('Step 3 of 4'), findsOneWidget);
      expect(await _store.loadInterests(), isEmpty);
    });

    testWidgets('Skip moves on without saving the choice', (tester) async {
      await _toStep2(tester);
      await _tap(tester, 'Music');
      await _tap(tester, 'Skip');
      expect(find.text('Step 3 of 4'), findsOneWidget);
      expect(await _store.loadInterests(), isEmpty);
      expect(await _store.isDone(), isFalse);
    });
  });

  group('step 3: which pictures they like', () {
    Future<void> toStep3(WidgetTester tester) async {
      await _toStep2(tester);
      await _tap(tester, 'Skip');
    }

    Future<MomentsPictureStyles> saved() => const PictureStylesStore().load();

    testWidgets('shows four tiles and a plain Continue', (tester) async {
      await toStep3(tester);
      expect(find.text('Step 3 of 4'), findsOneWidget);
      for (final text in ['Simple', 'Painted', 'Photo-style', 'Not sure yet']) {
        expect(find.text(text), findsOneWidget, reason: text);
        expect(_selected(tester, text), isFalse, reason: text);
      }
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('several may be chosen, and no tile changes size', (
      tester,
    ) async {
      await toStep3(tester);
      final tile = find.byKey(const ValueKey('style-simple'));
      final before = tester.getRect(tile);
      await _tap(tester, 'Simple');
      await _tap(tester, 'Painted');
      expect(_selected(tester, 'Simple'), isTrue);
      expect(_selected(tester, 'Painted'), isTrue);
      expect(tester.getRect(tile), before);
      expect(find.text('Continue · 2 chosen'), findsOneWidget);
    });

    testWidgets('Not sure yet clears the others, and they clear it', (
      tester,
    ) async {
      await toStep3(tester);
      await _tap(tester, 'Simple');
      await _tap(tester, 'Not sure yet');
      expect(_selected(tester, 'Simple'), isFalse);
      expect(_selected(tester, 'Not sure yet'), isTrue);
      expect(find.text('Continue'), findsOneWidget);
      await _tap(tester, 'Painted');
      expect(_selected(tester, 'Not sure yet'), isFalse);
      expect(_selected(tester, 'Painted'), isTrue);
    });

    testWidgets('the chosen styles come first and none is turned off', (
      tester,
    ) async {
      await toStep3(tester);
      await _tap(tester, 'Painted');
      await _tap(tester, 'Continue · 1 chosen');
      expect(find.text('Photos and names stay on this device'), findsOneWidget);
      expect((await saved()).enabled, [
        MomentsPictureStyle.painted,
        MomentsPictureStyle.photo,
        MomentsPictureStyle.simple,
        MomentsPictureStyle.oldDays,
      ]);
    });

    for (final way in ['Not sure yet', 'nothing', 'Skip']) {
      testWidgets('$way leaves every style on in the usual order', (
        tester,
      ) async {
        await toStep3(tester);
        await _tap(tester, 'Painted');
        await _tap(tester, way == 'Not sure yet' ? way : 'Painted');
        await _tap(tester, way == 'Skip' ? way : 'Continue');
        expect(find.text('Step 4 of 4'), findsOneWidget);
        expect((await saved()).enabled, MomentsPictureStyle.values);
      });
    }

    testWidgets('Back goes one step back and keeps what was chosen', (
      tester,
    ) async {
      await _toStep2(tester);
      await _tap(tester, 'Music');
      await _tap(tester, 'Continue · 1 chosen');
      await _tap(tester, 'Simple');
      await _tap(tester, 'Back');
      expect(find.text('What do they enjoy?'), findsOneWidget);
      expect(_selected(tester, 'Music'), isTrue);
      await _tap(tester, 'Back');
      expect(find.text('Who will play with you?'), findsOneWidget);
      expect(find.text('Back'), findsNothing);
      await _tap(tester, 'Mum or Dad');
      expect(_selected(tester, 'Music'), isTrue);
      await _tap(tester, 'Continue · 1 chosen');
      expect(_selected(tester, 'Simple'), isTrue);
      expect(await _store.isDone(), isFalse);
    });
  });

  group('step 4: privacy', () {
    testWidgets('shows the three lines and two buttons', (tester) async {
      await _toStep4(tester);
      expect(find.text('Step 4 of 4'), findsOneWidget);
      expect(find.text('Photos and names stay on this device'), findsOneWidget);
      expect(
        find.text('No account. They are never sent to us.'),
        findsOneWidget,
      );
      expect(find.text('Start playing'), findsOneWidget);
      expect(find.text('Add family photos'), findsOneWidget);
      // Device, not a make of phone: true on an iPad too.
      expect(find.textContaining('iPhone'), findsNothing);
    });

    testWidgets('Start playing finishes the first run and hands over', (
      tester,
    ) async {
      await _toStep4(tester);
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
      await _toStep4(tester);
      // The photos page shows a spinner while it loads, which never settles,
      // so let the route open and stop there.
      await tester.tap(find.text('Add family photos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(MomentsPhotosPage), findsOneWidget);
      // Opening photos does not finish the first run.
      expect(await _store.isDone(), isFalse);
      expect(_started, 0);

      await tester.tap(find.text('Carer area'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Step 4 of 4'), findsOneWidget);
      expect(find.text('Start playing'), findsOneWidget);
    });

    testWidgets('it is not shown again once finished', (tester) async {
      await _toStep4(tester);
      await _tap(tester, 'Start playing');
      await _pump(tester);
      expect(find.text('player home'), findsOneWidget);
      expect(find.text('Who will play with you?'), findsNothing);
    });
  });

  testWidgets('the whole flow works in Vietnamese', (tester) async {
    await _pump(tester, locale: const Locale('vi'));
    expect(find.text('Bước 1 trên 4'), findsOneWidget);
    expect(find.text('Ai sẽ chơi cùng bạn?'), findsOneWidget);
    expect(find.text('Bố hoặc mẹ'), findsOneWidget);
    expect(find.text('Ông, bà nội ngoại'), findsOneWidget);
    await _tap(tester, 'Bố hoặc mẹ');
    expect(find.text('Người ấy thích gì?'), findsOneWidget);
    expect(find.text('Món ăn'), findsOneWidget);
    await _tap(tester, 'Hoa');
    expect(find.text('Tiếp tục · đã chọn 1'), findsOneWidget);
    await _tap(tester, 'Tiếp tục · đã chọn 1');
    expect(find.text('Người ấy thích tranh nào?'), findsOneWidget);
    await _tap(tester, 'Đơn giản');
    await _tap(tester, 'Tiếp tục · đã chọn 1');
    expect(find.text('Ảnh và tên chỉ nằm trên máy này'), findsOneWidget);
    expect(
      find.text(
        'Không cần tài khoản. Ảnh và tên không bao giờ được gửi cho chúng tôi.',
      ),
      findsOneWidget,
    );
    expect(find.text('Bắt đầu chơi'), findsOneWidget);
    expect(find.text('Thêm ảnh gia đình'), findsOneWidget);
  });

  group('layout', () {
    for (final size in carerSizes) {
      for (final scale in [1.0, 2.0]) {
        final name = '${size.width.toInt()}x${size.height.toInt()} at $scale';
        for (final step in [1, 2, 3, 4]) {
          testWidgets('step $step fits at $name', (tester) async {
            await _pump(tester, size: size, textScale: scale);
            if (step > 1) await _tap(tester, 'Skip');
            if (step > 2) await _tap(tester, 'Skip');
            if (step > 3) await _tap(tester, 'Skip');
            expect(tester.takeException(), isNull);
            expectNoAllCapsText(tester);
            // Every control can be reached by scrolling.
            final scrollable = find.byType(Scrollable);
            expect(scrollable, findsWidgets);
            for (final button in [
              if (step == 1) 'Mum or Dad',
              if (step == 2 || step == 3) 'Continue',
              if (step == 4) 'Start playing',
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

    for (final language in ['en', 'de', 'vi']) {
      for (final width in [375.0, 402.0]) {
        testWidgets('Back, the step and Skip are one line each in $language '
            'at $width', (tester) async {
          await _pump(tester, size: Size(width, 874), locale: Locale(language));
          final l10n = lookupAppLocalizations(Locale(language));
          await _tap(tester, l10n.momentsSkip);
          final rects = [
            for (final text in [
              l10n.commonBack,
              l10n.momentsStepOf(2, 4),
              l10n.momentsSkip,
            ])
              tester.getRect(find.text(text)),
          ];
          for (final rect in rects) {
            expect(rect.height, lessThan(34));
          }
          // On one row, but in German: there the step goes under Back.
          if (language != 'de') {
            expect(rects[1].center.dy, closeTo(rects[0].center.dy, 2));
            expect(rects[2].center.dy, closeTo(rects[0].center.dy, 2));
          }
        });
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

  group('on an iPad', () {
    const portrait = Size(820, 1180);
    const landscape = Size(1180, 820);

    for (final size in [portrait, landscape]) {
      testWidgets('step 1 is a centred 2 × 2 grid at $size', (tester) async {
        await _pump(tester, size: size);
        final cards = [
          for (final name in [
            'Mum or Dad',
            'Grandparent',
            'Husband or wife',
            'Someone else',
          ])
            tester.getRect(find.text(name)),
        ];
        expect(cards[0].top, closeTo(cards[1].top, 1));
        expect(cards[2].top, closeTo(cards[3].top, 1));
        expect(cards[2].top, greaterThan(cards[0].bottom));
        expect(cards[1].left, greaterThan(cards[0].right));
        // The column is at most 600 wide and centred on the screen.
        final all = cards.reduce((a, b) => a.expandToInclude(b));
        expect(all.center.dx, closeTo(size.width / 2, 40));
        final card = tester.getRect(find.byType(MomentsChoiceCard).first);
        expect(card.width, lessThan(gmMFormMaxWidth / 2));
        // About 290 × 235 as in the hi-fi: words on top, the 148 person
        // standing on the bottom edge.
        expect(card.height, lessThan(270));
        final person = tester.getRect(find.byType(Image).first);
        expect(person.height, closeTo(gmMChoiceFigure, 0.5));
        // On the bottom edge: inside the 1.5 line, above the 4 pt ledge.
        expect(
          person.bottom,
          closeTo(card.bottom - gmMLedge - gmMStrokeChoice, 0.5),
        );
        expect(card.height, greaterThan(gmMTileMin));
        final column = tester
            .getRect(find.byType(MomentsChoiceCard).first)
            .expandToInclude(
              tester.getRect(find.byType(MomentsChoiceCard).last),
            );
        expect(column.width, lessThanOrEqualTo(gmMFormMaxWidth));
        // Centred top to bottom, with Step 1 and Skip at the top corners.
        expect(column.center.dy, closeTo(size.height / 2, 80));
        final step = tester.getRect(find.text('Step 1 of 4'));
        final skip = tester.getRect(find.text('Skip'));
        expect(step.left, lessThan(60));
        expect(skip.right, greaterThan(size.width - 60));
        expect(step.top, lessThan(80));
      });

      testWidgets('step 2 has 3 columns and Continue under the grid at $size', (
        tester,
      ) async {
        await _pump(tester, size: size);
        await _tap(tester, 'Skip');
        final tops = <double>{};
        for (final id in [
          'animals',
          'garden',
          'kitchen',
          'travel',
          'music',
          'home',
        ]) {
          final finder = find.byKey(ValueKey('interest-$id'));
          if (finder.evaluate().isEmpty) continue;
          tops.add(tester.getRect(finder).top);
        }
        expect(tops.length, lessThanOrEqualTo(2));
        final tiles = [
          for (final e in find.byType(MomentsInterestTile).evaluate())
            tester.getRect(find.byWidget(e.widget)),
        ];
        expect(tiles.length, 6);
        expect(tiles.where((r) => r.top == tiles.first.top).length, 3);
        final grid = tiles.reduce((a, b) => a.expandToInclude(b));
        final cont = tester.getRect(find.byType(MomentsCarerButton));
        expect(cont.top, greaterThan(grid.bottom));
        expect(cont.width, closeTo(grid.width, 1));
        expect(grid.width, lessThanOrEqualTo(gmMFormMaxWidth));
        expect(find.text('Skip'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('step 4 is a split picture screen at $size', (tester) async {
        await _toStep4Sized(tester, size);
        final button = tester.getRect(find.byType(MomentsPrimaryButton));
        if (size == landscape) {
          expect(button.left, greaterThanOrEqualTo(590));
          expect(button.width, lessThanOrEqualTo(gmMTabletSideColumn));
        } else {
          expect(
            tester.getRect(find.byType(MomentsSheet)).width,
            gmMTabletSheetWidth,
          );
          expect(button.center.dx, closeTo(410, 1));
        }
      });
    }

    testWidgets('a form that does not fit scrolls at 200% text', (
      tester,
    ) async {
      await _pump(tester, size: landscape, textScale: 2);
      expect(tester.takeException(), isNull);
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Someone else'));
      await tester.pump();
      expect(find.text('Someone else').hitTestable(), findsOneWidget);
      expect(scroll.position.maxScrollExtent, greaterThanOrEqualTo(0));
    });

    for (final size in const [
      Size(1024, 1366),
      Size(1366, 1024),
      Size(507, 1180),
    ]) {
      for (final scale in [1.0, 2.0]) {
        for (final step in [1, 2, 3, 4]) {
          testWidgets('step $step at $size and ${scale * 100}% text', (
            tester,
          ) async {
            await _pump(tester, size: size, textScale: scale);
            if (step > 1) await _tap(tester, 'Skip');
            if (step > 2) await _tap(tester, 'Skip');
            if (step > 3) await _tap(tester, 'Skip');
            expect(tester.takeException(), isNull);
            expectNoAllCapsText(tester);
          });
        }
      }
    }
  });

  testWidgets('GentleHomePage hands over to the Today session', (tester) async {
    await _pumpHome(tester);
    expect(find.text('Who will play with you?'), findsOneWidget);
    await _tap(tester, 'Skip');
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

  testWidgets('the first session plays a scene from the interests chosen', (
    tester,
  ) async {
    // Home picks its next scene before the first run saves interests; the
    // hand-over must pick again for them (QA 2026-12-14).
    for (var run = 0; run < 3; run++) {
      SharedPreferences.setMockInitialValues({});
      await _pumpHome(tester);
      await _tap(tester, 'Skip');
      await _tap(tester, 'Music');
      await _tap(tester, 'Continue · 1 chosen');
      await _tap(tester, 'Skip');
      await tester.tap(find.text('Start playing'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final page = tester.widget<TodaySessionPage>(
        find.byType(TodaySessionPage),
      );
      expect(page.scene?.themeId, 'music');
      await tester.pumpWidget(const SizedBox());
    }
  }, skip: !gmRedesign);

  for (final (chosen, playsTheme) in [
    ('Photo-style', true),
    ('Simple', true),
    ('Painted', false),
    ('Not sure yet', false),
  ]) {
    for (final unfinished in [false, true]) {
      testWidgets('Start playing after $chosen'
          '${unfinished ? ', with a painted session saved before' : ''}', (
        tester,
      ) async {
        if (unfinished) {
          await const TodayProgressStore().save(
            const TodayProgress(
              TodayStep.round2,
              sceneId: 'garden-pond',
              seed: 4,
            ),
          );
        }
        await _pumpHome(tester);
        await _tap(tester, 'Skip');
        await _tap(tester, 'Skip');
        await _tap(tester, chosen);
        await _tap(
          tester,
          chosen == 'Not sure yet' ? 'Continue' : 'Continue · 1 chosen',
        );
        await tester.tap(find.text('Start playing'));
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        if (!playsTheme) {
          final page = tester.widget<TodaySessionPage>(
            find.byType(TodaySessionPage),
          );
          expect(page.resume?.sceneId, unfinished ? 'garden-pond' : null);
          return;
        }
        expect(find.byType(TodaySessionPage), findsNothing);
        final tiles = tester.widgetList<MomentsPictureTile>(
          find.byType(MomentsPictureTile),
        );
        expect(tiles, isNotEmpty);
        for (final tile in tiles) {
          expect(
            (tile.image! as AssetImage).assetName.contains('photo_style/'),
            chosen == 'Photo-style',
          );
        }
        if (!unfinished) return;
        // The painted one waits on Home.
        expect(
          (await const TodayProgressStore().load())?.sceneId,
          'garden-pond',
        );
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        expect(find.text('Continue'), findsOneWidget);
      }, skip: !gmRedesign);
    }
  }

  testWidgets('after the hand-over, a break and Go to home show Continue', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _tap(tester, 'Skip');
    await _tap(tester, 'Skip');
    await _tap(tester, 'Skip');
    await _tap(tester, 'Start playing');
    expect(find.byType(TodaySessionPage), findsOneWidget);
    // One picture turned over, so the board has a place to keep.
    await tester.tap(find.byType(MomentsPictureTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Take a break'));
    await tester.pumpAndSettle();
    expect(find.text('Having a rest.'), findsOneWidget);
    await _tap(tester, 'Home');
    expect(find.byType(TodaySessionPage), findsNothing);
    // Home is back with the unfinished session, not the fresh Start state.
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Restart'), findsOneWidget);
    expect(find.text('Start'), findsNothing);
  }, skip: !gmRedesign);

  testWidgets('Start today again replays the scene Home shows, from round 1', (
    tester,
  ) async {
    // Home shows the unfinished scene; restarting must not pick another
    // (QA 2026-12-14).
    for (final id in const ['animals-woodland', 'music-hall', 'home-porch']) {
      SharedPreferences.setMockInitialValues({
        'moments_first_run_done_v1': true,
      });
      await const TodayProgressStore().save(
        TodayProgress(TodayStep.round2, sceneId: id, seed: 4),
      );
      await const TodayProgressStore().saveLastScene(id);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: gmBuildMomentsTheme(
            highContrast: false,
            area: GmMomentsArea.player,
          ),
          home: const GentleHomePage(),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.text('Restart'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final page = tester.widget<TodaySessionPage>(
        find.byType(TodaySessionPage),
      );
      expect(page.resume, isNull);
      expect(page.scene?.id, id);
      await tester.pumpWidget(const SizedBox());
    }
  }, skip: !gmRedesign);

  testWidgets('GentleHomePage shows no first run in the default build', (
    tester,
  ) async {
    await _pumpHome(tester);
    expect(find.text('Who will play with you?'), findsNothing);
  }, skip: gmRedesign);
}
