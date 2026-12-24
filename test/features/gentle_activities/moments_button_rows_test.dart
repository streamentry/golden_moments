import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/models/gentle_board.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_break_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_look_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_pairs_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_today_views.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/l10n/fallback_localizations.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

import 'moments_carer_harness.dart';

/// Buttons that belong together stay in one row on the smallest phones, at
/// every text size and in longer languages (DESIGN.md › Button rows).

/// The screen and its safe area.
const _phones = {
  'iPhone SE': (Size(375, 667), EdgeInsets.only(top: 20)),
  'iPhone 15 Pro': (Size(393, 852), EdgeInsets.only(top: 59, bottom: 34)),
};
const _scales = [1.0, 1.3, 2.0];
const _languages = ['en', 'de', 'vi'];

void _nothing() {}

Future<void> _pump(
  WidgetTester tester,
  Widget view, {
  required Size size,
  EdgeInsets safe = EdgeInsets.zero,
  double scale = 1,
  String language = 'en',
  bool still = true,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        padding: safe,
        viewPadding: safe,
        textScaler: TextScaler.linear(scale),
        disableAnimations: still,
      ),
      child: MaterialApp(
        key: UniqueKey(),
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
        home: view,
      ),
    ),
  );
  await tester.pump();
}

Widget _look() => MomentsLookView(
  themeName: 'Garden',
  themeShortName: 'garden',
  themeScene: momentsHomeScene,
  pictures: ActivityPicture.samples.take(1).toList(),
  onBack: _nothing,
  onChooseAnother: _nothing,
  onGoHome: _nothing,
);

Widget _home() => const MomentsHomeView(
  todayRound: 2,
  onStart: _nothing,
  onPicturePairs: _nothing,
  onLookTogether: _nothing,
  onDailyMoment: _nothing,
  onForCarers: _nothing,
  onContinue: _nothing,
  onStartAgain: _nothing,
);

Widget _break() => const MomentsBreakView(
  scene: momentsHomeScene,
  round: 2,
  onCarryOn: _nothing,
  onGoHome: _nothing,
  onStartRoundAgain: _nothing,
);

Widget _board() {
  final pictures = ActivityPicture.samples.take(2).toList();
  return MomentsPairsView(
    board: GentleBoard([for (final p in pictures) p.id]),
    pictures: {for (final p in pictures) p.id: p},
    keepVisible: true,
    idea: 'Ask: “What do you like about this picture?”',
    ideaOpen: false,
    onTile: (_) {},
    onTakeBreak: _nothing,
    onToggleIdea: _nothing,
    onPlayAgain: _nothing,
    onDone: _nothing,
    round: 1,
  );
}

/// The faces of the buttons in [row], from the start to the end.
List<Rect> _faces(WidgetTester tester, Finder row) => [
  for (final e
      in find
          .descendant(of: row, matching: find.byType(AnimatedContainer))
          .evaluate())
    tester.getRect(find.byWidget(e.widget)),
];

/// Every word in [area] is whole: none is wider than the lines it is on.
void _expectWholeWords(Finder area) {
  for (final e
      in find
          .descendant(of: area, matching: find.byType(RichText))
          .evaluate()) {
    final paragraph = e.renderObject! as RenderParagraph;
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(
      paragraph.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(paragraph.constraints.maxWidth + 0.5),
      reason: 'a word is broken in "${paragraph.text.toPlainText()}"',
    );
  }
}

void _expectOneRow(WidgetTester tester, Finder row, int count, Size size) {
  final faces = _faces(tester, row);
  expect(faces, hasLength(count));
  for (final face in faces) {
    expect(face.height, greaterThanOrEqualTo(gmTargetPrimary));
    expect(face.width, greaterThanOrEqualTo(gmTargetPrimary));
    expect(face.left, greaterThanOrEqualTo(0));
    expect(face.right, lessThanOrEqualTo(size.width));
    expect(face.center.dy, closeTo(faces.first.center.dy, 0.5));
  }
  for (var i = 1; i < faces.length; i++) {
    expect(faces[i].left, greaterThanOrEqualTo(faces[i - 1].right));
  }
  _expectWholeWords(row);
}

void main() {
  setUpAll(loadMomentsFonts);

  for (final MapEntry(key: phone, value: (size, safe)) in _phones.entries) {
    for (final scale in _scales) {
      for (final language in _languages) {
        final at = '$phone, ${(scale * 100).round()}%, $language';
        Future<void> pump(WidgetTester tester, Widget view) => _pump(
          tester,
          view,
          size: size,
          safe: safe,
          scale: scale,
          language: language,
        );

        testWidgets('Continue and Restart on Home: $at', (tester) async {
          await pump(tester, _home());
          _expectOneRow(tester, find.byType(MomentsButtonRow), 2, size);
          expect(tester.takeException(), isNull);
        });

        testWidgets('Restart and Home on a break: $at', (tester) async {
          await pump(tester, _break());
          _expectOneRow(tester, find.byType(MomentsButtonRow), 2, size);
          expect(tester.takeException(), isNull);
        });

        testWidgets('Look together, a picture and its end: $at', (
          tester,
        ) async {
          await pump(tester, _look());
          final steps = find.byType(MomentsStepButtons);
          _expectOneRow(tester, steps, 2, size);
          final [previous, next] = _faces(tester, steps);
          expect(previous.width, gmTargetHero);
          expect(previous.height, gmTargetHero);
          expect(next.width, greaterThan(previous.width * 2));
          expect(find.byType(MomentsExitButton), findsOneWidget);

          final main = find.byType(MomentsPrimaryButton);
          await tester.ensureVisible(main);
          await tester.tap(main);
          await tester.pump();
          _expectOneRow(tester, find.byType(MomentsButtonRow), 2, size);
          expect(tester.takeException(), isNull);
        });

        testWidgets('Take a break and the round on a board: $at', (
          tester,
        ) async {
          await pump(tester, _board());
          final bar = find.byType(MomentsPlayBar);
          final [face] = _faces(tester, bar);
          final dots = tester.getRect(find.byType(MomentsRoundDots));
          final l10n = lookupAppLocalizations(Locale(language));
          final words = tester.getRect(find.text(l10n.momentsCountOf(1, 3)));
          final progress = dots.expandToInclude(words);
          expect(progress.left, greaterThan(face.right));
          expect(progress.right, lessThanOrEqualTo(size.width));
          expect(progress.center.dy, closeTo(face.center.dy, 1));
          _expectWholeWords(bar);
          expect(find.byType(MomentsChip), findsNothing);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  group('icon and words', () {
    Future<(Rect, Rect)> restart(WidgetTester tester, double scale) async {
      await _pump(tester, _break(), size: const Size(375, 667), scale: scale);
      final row = find.byType(MomentsButtonRow);
      return (
        tester.getRect(
          find.descendant(of: row, matching: find.byType(MomentsIcon)).first,
        ),
        tester.getRect(find.text('Restart')),
      );
    }

    testWidgets('side by side at the usual text size', (tester) async {
      final (icon, words) = await restart(tester, 1);
      expect(icon.right, lessThan(words.left));
    });

    testWidgets('the icon goes above where the words need the room', (
      tester,
    ) async {
      // A label too long for half a row.
      await _pump(
        tester,
        Scaffold(
          body: MomentsButtonRow(const [
            MomentsRowButton(
              label: 'Restart this round',
              icon: GmMIcon.restart,
              onTap: _nothing,
            ),
            MomentsRowButton(
              label: 'Home',
              icon: GmMIcon.home,
              onTap: _nothing,
            ),
          ]),
        ),
        size: const Size(375, 667),
        scale: 2,
      );
      _expectOneRow(
        tester,
        find.byType(MomentsButtonRow),
        2,
        const Size(375, 667),
      );
      final icon = tester.getRect(find.byType(MomentsIcon).first);
      final words = tester.getRect(find.text('Restart this round'));
      expect(icon.bottom, lessThanOrEqualTo(words.top));
    });

    testWidgets('words grow to at most 140%', (tester) async {
      await restart(tester, 2);
      final text = tester.widget<Text>(find.text('Restart'));
      final size = text.style!.fontSize!;
      expect(text.textScaler!.scale(size) / size, lessThanOrEqualTo(1.4));
    });
  });

  testWidgets('the last button is 20 above the Home bar', (tester) async {
    final (size, safe) = _phones['iPhone 15 Pro']!;
    for (final view in [
      _break(),
      _look(),
      const MomentsPictureMomentView(
        scene: momentsRosesScene,
        roundLabel: 'Round 1 of 3',
        idea: 'Ask: “What do you like?”',
        primaryLabel: 'Next round',
        primaryIcon: GmMIcon.arrowRight,
        onPrimary: _nothing,
        onTakeBreak: _nothing,
      ),
    ]) {
      await _pump(tester, view, size: size, safe: safe);
      final last = tester.getRect(find.byType(AnimatedContainer).last).bottom;
      // The bar's top edge is 13 above the bottom of the screen.
      expect(size.height - 13 - last, greaterThanOrEqualTo(20));
    }
  });

  testWidgets('Hide and Show are one size', (tester) async {
    await _pump(tester, _look(), size: const Size(375, 667), still: false);
    final button = find.byType(MomentsOutlineButton);
    final before = tester.getRect(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Show'), findsOneWidget);
    expect(tester.getSize(button), before.size);
  });

  testWidgets('icon-only Previous has its spoken name', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _look(), size: const Size(375, 667));
    expect(find.text('Previous'), findsNothing);
    expect(find.bySemanticsLabel('Previous'), findsOneWidget);
    handle.dispose();
  });
}
