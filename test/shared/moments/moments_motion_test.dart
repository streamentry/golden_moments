import 'package:flutter/gestures.dart' show kPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

const _size = Size(390, 844);

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  bool still = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = _size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(home, still: still));
  await tester.pumpAndSettle();
}

Widget _app(Widget home, {bool still = false}) => MediaQuery(
  data: MediaQueryData(size: _size, disableAnimations: still),
  child: MaterialApp(
    theme: gmBuildMomentsTheme(highContrast: false, area: GmMomentsArea.player),
    home: home,
  ),
);

void _noop() {}

Widget _tile(MomentsTileState state) => Scaffold(
  body: Center(
    child: SizedBox.square(
      dimension: gmMTileMin + gmMSection,
      child: MomentsPictureTile(
        key: const ValueKey('tile'),
        label: 'Rose',
        nameRoom: 32,
        image: null,
        state: state,
        semanticsLabel: 'Rose',
        onTap: _noop,
      ),
    ),
  ),
);

/// The y offset of the button's face: 0 at rest, the ledge when sunk.
double _faceOffset(WidgetTester tester) {
  final transform = tester.widget<Transform>(
    find
        .descendant(
          of: find.byType(MomentsPrimaryButton),
          matching: find.byType(Transform),
        )
        .first,
  );
  return transform.transform.getTranslation().y;
}

/// Any rotation drawn inside the tile (the flip).
bool _rotated(WidgetTester tester) => tester
    .widgetList<Transform>(
      find.descendant(
        of: find.byKey(const ValueKey('tile')),
        matching: find.byType(Transform),
      ),
    )
    .any((t) => t.transform.entry(0, 0) < 0.999);

void main() {
  group('press', () {
    const button = Scaffold(
      body: Center(
        child: MomentsPrimaryButton(label: 'Start', onTap: _noop),
      ),
    );

    testWidgets('a held button sinks onto its ledge and comes back', (
      tester,
    ) async {
      await _pump(tester, button);
      expect(_faceOffset(tester), 0);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Start')),
      );
      // The press shows once the tap is sure (kPressTimeout), then sinks.
      await tester.pump(kPressTimeout);
      await tester.pump(const Duration(milliseconds: gmMDurationFeedback));
      expect(_faceOffset(tester), closeTo(gmMLedge, 0.01));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_faceOffset(tester), 0);
    });

    testWidgets('a quick tap still sinks all the way, then rises', (
      tester,
    ) async {
      await _pump(tester, button);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Start')),
      );
      await gesture.up();
      var deepest = 0.0;
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final y = _faceOffset(tester);
        if (y > deepest) deepest = y;
      }
      expect(deepest, closeTo(gmMLedge, 0.01));
      await tester.pumpAndSettle();
      expect(_faceOffset(tester), 0);
    });

    testWidgets('with Reduce Motion only the colour changes', (tester) async {
      await _pump(tester, button, still: true);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Start')),
      );
      await tester.pump(kPressTimeout);
      await tester.pump(const Duration(milliseconds: gmMDurationFeedback));
      expect(_faceOffset(tester), 0);
      await gesture.up();
      await tester.pumpAndSettle();
    });
  });

  group('tile', () {
    testWidgets('turns over in place: rotates, never moves or resizes', (
      tester,
    ) async {
      await _pump(tester, _tile(MomentsTileState.faceDown));
      final rect = tester.getRect(find.byKey(const ValueKey('tile')));
      await tester.pumpWidget(_app(_tile(MomentsTileState.idle)));
      var turned = false;
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        turned |= _rotated(tester);
        expect(tester.getRect(find.byKey(const ValueKey('tile'))), rect);
      }
      expect(turned, isTrue);
      await tester.pumpAndSettle();
      expect(_rotated(tester), isFalse);
      expect(find.text('Rose'), findsOneWidget);
    });

    testWidgets('with Reduce Motion it changes face at once', (tester) async {
      await _pump(tester, _tile(MomentsTileState.faceDown), still: true);
      await tester.pumpWidget(_app(_tile(MomentsTileState.idle), still: true));
      await tester.pump();
      expect(_rotated(tester), isFalse);
      expect(find.text('Rose'), findsOneWidget);
    });

    testWidgets('a match dims over 200 ms and the tick fades in', (
      tester,
    ) async {
      await _pump(tester, _tile(MomentsTileState.selected));
      await tester.pumpWidget(_app(_tile(MomentsTileState.matched)));
      final dim = tester.widget<AnimatedOpacity>(
        find.byWidgetPredicate(
          (w) => w is AnimatedOpacity && w.opacity == gmMDimmedOpacity,
        ),
      );
      expect(dim.duration, const Duration(milliseconds: gmMDurationTransition));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is MomentsIcon && w.icon == GmMIcon.check,
        ),
        findsOneWidget,
      );
    });
  });

  group('fade through', () {
    Widget step(String word, {bool still = false}) => MediaQuery(
      data: MediaQueryData(size: _size, disableAnimations: still),
      child: MaterialApp(
        home: MomentsFadeThrough(
          child: KeyedSubtree(key: ValueKey(word), child: Text(word)),
        ),
      ),
    );

    testWidgets('the old step goes at once and the new one fades in', (
      tester,
    ) async {
      await tester.pumpWidget(step('One'));
      await tester.pumpWidget(step('Two'));
      await tester.pump(const Duration(milliseconds: 50));
      double opacityOf(String word) => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.text(word),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      expect(opacityOf('One'), 0);
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.text('Two'),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(find.text('Two'), findsOneWidget);
    });

    testWidgets('with Reduce Motion the change is instant', (tester) async {
      await tester.pumpWidget(step('One', still: true));
      await tester.pumpWidget(step('Two', still: true));
      await tester.pump();
      expect(find.text('One'), findsNothing);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('player route', () {
    Widget home() => Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              MomentsPlayerRoute<void>(
                builder: (_) => const Scaffold(body: Text('Next')),
              ),
            ),
            child: const Text('Home'),
          ),
        ),
      ),
    );

    testWidgets('fades in over 200 ms; the page below never moves', (
      tester,
    ) async {
      await _pump(tester, home());
      final below = tester.getRect(find.text('Home'));
      await tester.tap(find.text('Home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getRect(find.text('Home')), below);
      expect(tester.getTopLeft(find.text('Next')).dx, 0);
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Next'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('a swipe from the left edge goes back', (tester) async {
      await _pump(tester, home());
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Next'), findsOneWidget);
      final gesture = await tester.startGesture(const Offset(5, 400));
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();
      // Mid-swipe the page follows the finger.
      expect(tester.getTopLeft(find.text('Next')).dx, greaterThan(50));
      await gesture.moveBy(const Offset(200, 0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('Next'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });
  });

  group('prompt box', () {
    testWidgets('opening and folding resize over 200 ms, instant when still', (
      tester,
    ) async {
      Future<double> fold({required bool still}) async {
        double height() => tester.getSize(find.byType(MomentsPromptBox)).height;
        Widget box(String? body) => Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: MomentsPromptBox(title: 'Conversation idea', body: body),
          ),
        );
        await _pump(tester, box('Hello'), still: still);
        final open = height();
        await tester.pumpWidget(_app(box(null), still: still));
        final first = height();
        await tester.pumpAndSettle();
        expect(height(), lessThan(open));
        return first - height();
      }

      expect(await fold(still: false), greaterThan(0));
      expect(await fold(still: true), 0);
      expect(tester.takeException(), isNull);
    });
  });
}
