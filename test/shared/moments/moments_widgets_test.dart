import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  GmMomentsArea area = GmMomentsArea.player,
  bool highContrast = false,
  double textScale = 1,
  bool disableAnimations = false,
  Size size = const Size(390, 844),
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
        disableAnimations: disableAnimations,
      ),
      child: MaterialApp(
        theme: gmBuildMomentsTheme(highContrast: highContrast, area: area),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(gmMSheetMargin),
            child: child,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _noop() {}

Widget _tile(MomentsTileState state, {String spoken = 'Rose'}) =>
    SizedBox.square(
      dimension: gmMTileMin + gmMSection,
      child: MomentsPictureTile(
        label: 'Rose',
        nameRoom: 32,
        image: null,
        state: state,
        semanticsLabel: spoken,
        onTap: _noop,
      ),
    );

/// Every player sample, used for the layout sweeps.
Widget _playerSamples() => MomentsSheet(
  children: [
    const MomentsPrimaryButton(
      label: 'Start a gentle game together',
      onTap: _noop,
    ),
    const SizedBox(height: gmMStack),
    const MomentsSecondaryButton(
      label: 'Take a break',
      icon: GmMIcon.pause,
      onTap: _noop,
    ),
    const SizedBox(height: gmMStack),
    const Wrap(
      spacing: gmMStack,
      runSpacing: gmMStack,
      children: [
        MomentsOutlineButton(label: 'Hide', onTap: _noop),
        MomentsChip(label: 'For carers', icon: GmMIcon.carer, onTap: _noop),
        MomentsChip(label: 'Round 1 of 3'),
      ],
    ),
    const SizedBox(height: gmMStack),
    Wrap(
      spacing: gmMTileGap,
      runSpacing: gmMTileGap,
      children: [for (final s in MomentsTileState.values) _tile(s)],
    ),
    const SizedBox(height: gmMStack),
    const MomentsActivityTile(
      label: 'Picture pairs',
      illustration: MomentsIcon(GmMIcon.photo),
      onTap: _noop,
    ),
    const SizedBox(height: gmMStack),
    const MomentsPromptBox(
      title: 'Conversation idea',
      body: 'Ask: “What color flowers do you like best?”',
      action: MomentsOutlineButton(label: 'Hide', onTap: _noop),
    ),
  ],
);

Widget _carerSamples() => const Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    MomentsCarerGroupLabel('Help during play'),
    MomentsCarerCard(
      rows: [
        MomentsCarerRow(
          title: 'Family photos',
          subtitle: '12 photos on this iPhone',
          leadingIcon: GmMIcon.photo,
          onTap: _noop,
        ),
        MomentsCarerRow(title: 'Reminders', leadingIcon: GmMIcon.bell),
      ],
    ),
    SizedBox(height: gmMStack),
    MomentsCarerButton(label: 'Add photos', icon: GmMIcon.plus, onTap: _noop),
    SizedBox(height: gmMStack),
    MomentsCarerButton(label: 'Not now', outlined: true, onTap: _noop),
  ],
);

double _height(WidgetTester tester, Finder finder) =>
    tester.getSize(finder).height;

void main() {
  _foilSweepTests();
  group('minimum sizes', () {
    testWidgets('primary button face is at least 64 plus its ledge', (
      tester,
    ) async {
      await _pump(
        tester,
        const MomentsPrimaryButton(label: 'Start', onTap: _noop),
      );
      expect(
        _height(tester, find.byType(MomentsPrimaryButton)),
        greaterThanOrEqualTo(gmTargetHero + gmMLedge),
      );
    });

    testWidgets('primary button never stretches past 400 on a wide phone', (
      tester,
    ) async {
      await _pump(
        tester,
        const MomentsSheet(
          children: [MomentsPrimaryButton(label: 'Start', onTap: _noop)],
        ),
        size: const Size(844, 390),
      );
      expect(
        tester
            .getSize(
              find.descendant(
                of: find.byType(MomentsPrimaryButton),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .width,
        lessThanOrEqualTo(gmMButtonMaxWidth),
      );
    });

    for (final size in const [Size(820, 1180), Size(1180, 820)]) {
      testWidgets('on an iPad $size every button is the column width', (
        tester,
      ) async {
        await _pump(
          tester,
          const SizedBox(
            width: gmMTabletSideColumn,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MomentsPrimaryButton(label: 'Start', onTap: _noop),
                MomentsOutlineButton(label: 'Go', onTap: _noop),
              ],
            ),
          ),
          size: size,
        );
        expect(
          tester.getSize(find.byType(MomentsPrimaryButton)).width,
          gmMTabletSideColumn,
        );
        expect(
          tester.getSize(find.byType(MomentsOutlineButton)).width,
          gmMTabletSideColumn,
        );
      });
    }

    testWidgets('player controls are at least 56', (tester) async {
      await _pump(
        tester,
        const Column(
          children: [
            MomentsSecondaryButton(
              label: 'Take a break',
              icon: GmMIcon.pause,
              onTap: _noop,
            ),
            MomentsOutlineButton(label: 'Hide', onTap: _noop),
            MomentsChip(label: 'For carers', onTap: _noop),
          ],
        ),
      );
      for (final type in [
        MomentsSecondaryButton,
        MomentsOutlineButton,
        MomentsChip,
      ]) {
        expect(
          _height(tester, find.byType(type)),
          greaterThanOrEqualTo(gmTargetPrimary),
          reason: '$type',
        );
      }
    });

    testWidgets('status chip is at least 48 and not a button', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, const MomentsChip(label: 'Round 1 of 3'));
      expect(
        _height(tester, find.byType(MomentsChip)),
        greaterThanOrEqualTo(gmTargetMin),
      );
      expect(
        tester.getSemantics(find.text('Round 1 of 3')),
        isNot(matchesSemantics(isButton: true)),
      );
      handle.dispose();
    });

    testWidgets('picture and activity tiles are at least 120', (tester) async {
      await _pump(
        tester,
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MomentsPictureTile(
              label: 'Rose',
              nameRoom: 32,
              image: null,
              state: MomentsTileState.idle,
              semanticsLabel: 'Rose',
            ),
            MomentsActivityTile(
              label: 'Pairs',
              illustration: SizedBox.shrink(),
            ),
          ],
        ),
      );
      for (final type in [MomentsPictureTile, MomentsActivityTile]) {
        final size = tester.getSize(find.byType(type));
        expect(size.width, greaterThanOrEqualTo(gmMTileMin), reason: '$type');
        expect(size.height, greaterThanOrEqualTo(gmMTileMin), reason: '$type');
      }
    });

    testWidgets('Home activity marks keep the hi-fi proportions', (
      tester,
    ) async {
      await _pump(
        tester,
        const Column(children: [MomentsPairsMark(), MomentsLookTogetherMark()]),
      );
      final prints = find.byType(MomentsLandscapePrint);
      expect(prints, findsNWidgets(3));
      final narrow = tester.getSize(prints.first);
      final wide = tester.getSize(prints.last);
      // 50.3 × 62.8 and 108.9 × 62.8 in the hi-fi.
      expect(narrow.height, gmMBadgeSize * 1.75);
      expect(narrow.width / narrow.height, closeTo(0.8, 0.01));
      expect(wide.width / wide.height, closeTo(1.733, 0.01));
      expect(tester.takeException(), isNull);
    });

    testWidgets('carer rows and buttons are at least 56', (tester) async {
      await _pump(tester, _carerSamples(), area: GmMomentsArea.carer);
      for (final finder in [
        find.byType(MomentsCarerRow).first,
        find.byType(MomentsCarerRow).last,
        find.byType(MomentsCarerButton).first,
      ]) {
        expect(_height(tester, finder), greaterThanOrEqualTo(gmTargetPrimary));
      }
    });
  });

  group('picture tile states', () {
    testWidgets('idle and matched tiles are announced with the given label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        _tile(MomentsTileState.matched, spoken: 'Rose, pair found'),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Rose, pair found')),
        matchesSemantics(
          label: 'Rose, pair found',
          isButton: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('selected tile is marked selected and has no tick', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _tile(MomentsTileState.selected));
      final data = tester
          .getSemantics(find.bySemanticsLabel('Rose'))
          .getSemanticsData();
      expect(data.flagsCollection.isSelected, Tristate.isTrue);
      // A tick means matched only.
      expect(
        find.descendant(
          of: find.byType(MomentsPictureTile),
          matching: find.byWidgetPredicate(
            (w) => w is MomentsIcon && w.icon == GmMIcon.check,
          ),
        ),
        findsNothing,
      );
      handle.dispose();
    });

    testWidgets('matched tile dims its picture as well as the tick', (
      tester,
    ) async {
      bool dims(Widget w) =>
          w is AnimatedOpacity && w.opacity == gmMDimmedOpacity;
      await _pump(tester, _tile(MomentsTileState.matched));
      expect(
        find.descendant(
          of: find.byType(MomentsPictureTile),
          matching: find.byWidgetPredicate(dims),
        ),
        findsOneWidget,
      );
      await _pump(tester, _tile(MomentsTileState.idle));
      expect(find.byWidgetPredicate(dims), findsNothing);
    });

    testWidgets('face-down tile draws a lattice back, not a blank square', (
      tester,
    ) async {
      await _pump(tester, _tile(MomentsTileState.faceDown));
      expect(
        find.descendant(
          of: find.byType(MomentsPictureTile),
          matching: find.byWidgetPredicate(
            (w) =>
                w is CustomPaint &&
                w.painter.runtimeType.toString() == '_TileBackPainter',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('matched tile shows a tick badge, not colour alone', (
      tester,
    ) async {
      await _pump(tester, _tile(MomentsTileState.matched));
      expect(
        find.byWidgetPredicate(
          (w) => w is MomentsIcon && w.icon == GmMIcon.check,
        ),
        findsOneWidget,
      );
    });

    testWidgets('face-down tile shows and announces no picture name', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        _tile(MomentsTileState.faceDown, spoken: 'Picture 3, face down'),
      );
      expect(find.text('Rose'), findsNothing);
      expect(find.bySemanticsLabel('Picture 3, face down'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Rose')), findsNothing);
      handle.dispose();
    });

    testWidgets('dimmed tile stays visible and tappable', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        SizedBox.square(
          dimension: gmMTileMin,
          child: MomentsPictureTile(
            label: 'Rose',
            nameRoom: 32,
            image: null,
            state: MomentsTileState.dimmed,
            semanticsLabel: 'Rose',
            onTap: () => taps++,
          ),
        ),
      );
      final opacity = tester.widget<AnimatedOpacity>(
        find.byWidgetPredicate((w) => w is AnimatedOpacity && w.opacity < 1),
      );
      expect(opacity.opacity, gmMDimmedOpacity);
      expect(opacity.opacity, greaterThan(0));
      await tester.tap(find.byType(MomentsPictureTile));
      expect(taps, 1);
    });
  });

  group('behaviour', () {
    testWidgets('buttons are announced as buttons and disable without onTap', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        const Column(
          children: [
            MomentsPrimaryButton(label: 'Start', onTap: _noop),
            MomentsPrimaryButton(label: 'Later'),
          ],
        ),
      );
      final on = tester.getSemantics(find.text('Start')).getSemanticsData();
      final off = tester.getSemantics(find.text('Later')).getSemanticsData();
      expect(on.flagsCollection.isButton, isTrue);
      expect(on.flagsCollection.isEnabled, Tristate.isTrue);
      expect(off.flagsCollection.isEnabled, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('pressable blocks draw a solid 4 pt ledge, never a blur', (
      tester,
    ) async {
      await _pump(tester, _playerSamples());
      final ledges = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((c) => c.decoration)
          .whereType<ShapeDecoration>()
          .expand((d) => d.shadows ?? const <BoxShadow>[])
          .toList();
      expect(ledges, isNotEmpty);
      for (final shadow in ledges) {
        expect(shadow.offset, const Offset(0, gmMLedge));
        expect(shadow.blurRadius, 0);
        expect(shadow.spreadRadius, 0);
      }
    });

    testWidgets('keyboard focus draws a ring and Enter activates', (
      tester,
    ) async {
      var taps = 0;
      await _pump(
        tester,
        MomentsPrimaryButton(label: 'Start', onTap: () => taps++),
      );
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      final paintsBefore = find
          .descendant(
            of: find.byType(MomentsPrimaryButton),
            matching: find.byType(CustomPaint),
          )
          .evaluate()
          .length;
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final paintsAfter = find
          .descendant(
            of: find.byType(MomentsPrimaryButton),
            matching: find.byType(CustomPaint),
          )
          .evaluate()
          .length;
      expect(paintsAfter, paintsBefore + 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('press feedback is instant with reduced motion', (
      tester,
    ) async {
      await _pump(
        tester,
        const MomentsPrimaryButton(label: 'Start', onTap: _noop),
        disableAnimations: true,
      );
      final container = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      expect(container.duration, Duration.zero);
    });

    testWidgets('press feedback takes 150 ms otherwise', (tester) async {
      await _pump(
        tester,
        const MomentsPrimaryButton(label: 'Start', onTap: _noop),
      );
      final container = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      expect(
        container.duration,
        const Duration(milliseconds: gmMDurationFeedback),
      );
    });

    testWidgets('button label respects its Dynamic Type cap', (tester) async {
      await _pump(
        tester,
        const MomentsPrimaryButton(label: 'Start', onTap: _noop),
        textScale: 3,
      );
      final text = tester.widget<Text>(find.text('Start'));
      final size = text.style!.fontSize!;
      expect(text.textScaler!.scale(size), lessThanOrEqualTo(gmMCapButton));
    });

    testWidgets('long labels wrap instead of truncating', (tester) async {
      await _pump(
        tester,
        const SizedBox(
          width: gmMTileMin * 2,
          child: MomentsPrimaryButton(
            label: 'Start a gentle game together now',
            onTap: _noop,
          ),
        ),
        textScale: 2,
      );
      final text = tester.widget<Text>(
        find.text('Start a gentle game together now'),
      );
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      expect(text.maxLines, isNull);
    });
  });

  group('no overflow', () {
    for (final size in const [Size(320, 568), Size(390, 844)]) {
      for (final highContrast in [false, true]) {
        final mode = highContrast ? 'high contrast' : 'standard';
        testWidgets('player samples at 200% on $size, $mode', (tester) async {
          await _pump(
            tester,
            _playerSamples(),
            textScale: 2,
            size: size,
            highContrast: highContrast,
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('carer samples at 200% on $size, $mode', (tester) async {
          await _pump(
            tester,
            _carerSamples(),
            area: GmMomentsArea.carer,
            textScale: 2,
            size: size,
            highContrast: highContrast,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  testWidgets('gallery builds in both contrast modes', (tester) async {
    await _pump(tester, const SizedBox(height: 4000, child: MomentsGallery()));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a face-down tile of a scene with sound and movement gets the '
      'foil edge; face up it does not', (tester) async {
    Future<void> pump(MomentsTileState state) => tester.pumpWidget(
      MaterialApp(
        theme: gmBuildMomentsTheme(
          highContrast: false,
          area: GmMomentsArea.player,
        ),
        home: Center(
          child: SizedBox.square(
            dimension: 160,
            child: MomentsPictureTile(
              label: 'Rose',
              nameRoom: 32,
              image: null,
              state: state,
              semanticsLabel: 'Picture',
              foil: true,
            ),
          ),
        ),
      ),
    );
    bool hasFoil() => find
        .byWidgetPredicate(
          (w) => w is CustomPaint && w.foregroundPainter is MomentsFoilPainter,
        )
        .evaluate()
        .isNotEmpty;
    await pump(MomentsTileState.faceDown);
    expect(hasFoil(), isTrue);
    await pump(MomentsTileState.idle);
    await tester.pumpAndSettle();
    expect(hasFoil(), isFalse);
  });
}

void _foilSweepTests() {
  group('foil scene card light sweep', () {
    const card = MomentsFoilSceneCard(
      label: 'Lawn and pond',
      line: 'Ripples and a dragonfly',
      image: AssetImage('assets/images/moments/interest_garden.jpg'),
      onTap: _noop,
    );

    setUp(() => momentsFoilSweepEnabled = true);
    tearDown(() => momentsFoilSweepEnabled = false);

    test('passes in 2.4 s from corner to corner, then rests', () {
      const pass =
          gmMDurationFoilSweep / (gmMDurationFoilSweep + gmMDurationFoilRest);
      expect(momentsFoilSweepAt(0), 0);
      expect(momentsFoilSweepAt(pass), closeTo(1, 1e-9));
      expect(momentsFoilSweepAt(pass / 2), closeTo(0.5, 1e-9));
      expect(momentsFoilSweepAt(pass + 0.01), isNull);
      expect(momentsFoilSweepAt(1), isNull);
    });

    testWidgets('the light keeps moving on the rim and the picture', (
      tester,
    ) async {
      // Not `_pump`: the sweep repeats, so the tree never settles.
      await tester.pumpWidget(
        MaterialApp(
          theme: gmBuildMomentsTheme(
            highContrast: false,
            area: GmMomentsArea.player,
          ),
          home: const Scaffold(body: SingleChildScrollView(child: card)),
        ),
      );
      final controllers = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .expand((p) => [p.painter, p.foregroundPainter])
          .whereType<MomentsFoilSweepPainter>()
          .toList();
      expect(controllers, hasLength(2));
      expect(controllers.where((p) => p.rim), hasLength(1));
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is MomentsFoilRimPainter,
        ),
        findsOneWidget,
      );
      final before = controllers.first.cycle.value;
      await tester.pump(const Duration(milliseconds: 500));
      expect(controllers.first.cycle.value, isNot(before));
      expect(tester.binding.hasScheduledFrame, isTrue);
    });

    testWidgets('with Reduce Motion the light never passes', (tester) async {
      await _pump(tester, card, disableAnimations: true);
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .expand((p) => [p.painter, p.foregroundPainter])
          .whereType<MomentsFoilSweepPainter>()
          .first;
      expect(painter.cycle.isAnimating, isFalse);
      expect(momentsFoilSweepAt(painter.cycle.value), isNull);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('carer row layout (QA 2026-12-14)', () {
    // Real glyph widths: whether a line fits is what is tested.
    setUpAll(() async {
      final atkinson = FontLoader(gmMFontFamily)
        ..addFont(
          rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
        );
      await atkinson.load();
    });

    Future<void> row(
      WidgetTester tester, {
      required double width,
      double textScale = 1,
      bool current = false,
    }) => _pump(
      tester,
      Center(
        child: SizedBox(
          width: width,
          child: MomentsCarerRow(
            title: 'Support level',
            leadingIcon: GmMIcon.sliders,
            value: '3 · 4 face down',
            current: current,
            onTap: _noop,
          ),
        ),
      ),
      area: GmMomentsArea.carer,
      textScale: textScale,
      size: const Size(1180, 820),
    );

    double lines(WidgetTester tester, String text) {
      final rect = tester.getRect(find.text(text));
      final style = tester.widget<Text>(find.text(text)).style!;
      return rect.height / (style.fontSize! * style.height!);
    }

    testWidgets('a narrow sidebar puts the value under a one-line title', (
      tester,
    ) async {
      // Narrower than "Support level" in bold beside its value.
      await row(tester, width: 340, current: true);
      expect(lines(tester, 'Support level'), closeTo(1, 0.2));
      expect(lines(tester, '3 · 4 face down'), closeTo(1, 0.2));
      final title = tester.getRect(find.text('Support level'));
      final value = tester.getRect(find.text('3 · 4 face down'));
      expect(value.top, greaterThanOrEqualTo(title.bottom - 1));
    });

    testWidgets('with room the value stays beside the title', (tester) async {
      await row(tester, width: 600, current: true);
      final title = tester.getRect(find.text('Support level'));
      final value = tester.getRect(find.text('3 · 4 face down'));
      expect(value.center.dy, closeTo(title.center.dy, 1));
      expect(value.left, greaterThan(title.right));
    });

    testWidgets('at 200% text the icon is centred against the text', (
      tester,
    ) async {
      await row(tester, width: 378, textScale: 2);
      final icon = tester.getRect(find.byType(MomentsIcon).first);
      final title = tester.getRect(find.text('Support level'));
      final value = tester.getRect(find.text('3 · 4 face down'));
      final text = title.expandToInclude(value);
      expect(icon.center.dy, closeTo(text.center.dy, 1));
    });
  });
}
