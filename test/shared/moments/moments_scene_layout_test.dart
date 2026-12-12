import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The shipped Moments families, so wrapping and overflow are measured with
/// real glyph widths rather than the wide square test font.
Future<void> _loadMomentsFonts() async {
  final atkinson = FontLoader(gmMFontFamily)
    ..addFont(
      rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
    );
  final charis = FontLoader(gmMDisplayFontFamily)
    ..addFont(rootBundle.load('assets/fonts/Charis-Bold.ttf'));
  await Future.wait([atkinson.load(), charis.load()]);
}

const _content = Key('content');

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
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
      ),
      child: MaterialApp(
        theme: gmBuildMomentsTheme(
          highContrast: false,
          area: GmMomentsArea.player,
        ),
        home: Builder(
          builder: (context) {
            final theme = Theme.of(context);
            return MomentsSceneLayout(
              scene: momentsHomeScene,
              children: [
                MomentsCappedText(
                  'A title that may wrap onto a second line',
                  key: _content,
                  style: theme.textTheme.displaySmall,
                  cap: gmMCapDisplay,
                ),
                const SizedBox(height: gmMSheetInset),
                MomentsPrimaryButton(label: 'First', onTap: () {}),
                const SizedBox(height: gmMBoxInset),
                MomentsOutlineButton(label: 'Last', onTap: () {}),
              ],
            );
          },
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder get _scene => find.byWidgetPredicate(
  (w) =>
      w is DecoratedBox &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).image?.image == momentsHomeScene,
);

void main() {
  setUpAll(_loadMomentsFonts);

  testWidgets('the scene is decorative and the content is shown', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(_scene, findsOneWidget);
    expect(
      find.ancestor(of: _scene, matching: find.byType(ExcludeSemantics)),
      findsWidgets,
    );
    expect(find.byKey(_content), findsOneWidget);
    expect(find.text('First').hitTestable(), findsOneWidget);
    expect(find.text('Last').hitTestable(), findsOneWidget);
    handle.dispose();
  });

  testWidgets('on a phone at 100% the picture fills the rest of the screen', (
    tester,
  ) async {
    await _pump(tester);
    final picture = tester.getRect(_scene);
    expect(picture.top, 0);
    expect(picture.width, 390);
    expect(picture.height, greaterThanOrEqualTo(844 * momentsSceneMinFraction));
    // Nothing to scroll: the content ends at the bottom of the screen.
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scroll.position.maxScrollExtent, 0);
  });

  group('fits every screen', () {
    for (final size in const [
      Size(320, 568),
      Size(375, 667),
      Size(390, 844),
      Size(820, 1180),
      Size(1180, 820),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('$size at ${scale * 100}% text', (tester) async {
          await _pump(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          // The picture keeps at least its minimum share and full width.
          final picture = tester.getRect(_scene);
          expect(picture.width, size.width);
          expect(
            picture.height,
            greaterThanOrEqualTo(size.height * momentsSceneMinFraction - 0.5),
          );
          // Everything stays reachable, by scrolling if it must.
          await tester.scrollUntilVisible(
            find.text('Last'),
            100,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Last').hitTestable(), findsOneWidget);
        });
      }
    }

    testWidgets('the content stays at most 640 wide on iPad', (tester) async {
      await _pump(tester, size: const Size(1180, 820));
      expect(
        tester.getSize(find.byKey(_content)).width,
        lessThanOrEqualTo(gmMSheetMaxWidth),
      );
      expect(
        tester.getSize(find.byType(MomentsOutlineButton)).width,
        lessThanOrEqualTo(gmMSheetMaxWidth),
      );
      // The content is centred under the full-width picture.
      final content = tester.getRect(find.byType(MomentsOutlineButton));
      expect(content.center.dx, closeTo(1180 / 2, 1));
      expect(tester.getRect(_scene).width, 1180);
    });
  });

  group('optional picture settings', () {
    Future<void> pumpWith(
      WidgetTester tester, {
      VoidCallback? onBack,
      String? sceneLabel,
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: gmBuildMomentsTheme(
            highContrast: false,
            area: GmMomentsArea.player,
          ),
          home: MomentsSceneLayout(
            scene: momentsHomeScene,
            sceneFit: BoxFit.contain,
            sceneBackground: gmMPlayerTextSecondary,
            sceneLabel: sceneLabel,
            onBack: onBack,
            backLabel: 'Back',
            children: [MomentsPrimaryButton(label: 'First', onTap: () {})],
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('fit and paper colour reach the picture', (tester) async {
      await pumpWith(tester);
      final decoration =
          tester.widget<DecoratedBox>(_scene).decoration as BoxDecoration;
      expect(decoration.image?.fit, BoxFit.contain);
      expect(decoration.color, gmMPlayerTextSecondary);
    });

    testWidgets('a label names the picture; without one it is silent', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpWith(tester, sceneLabel: 'Sunflower');
      expect(find.bySemanticsLabel('Sunflower'), findsOneWidget);
      await pumpWith(tester);
      expect(find.bySemanticsLabel('Sunflower'), findsNothing);
      handle.dispose();
    });

    testWidgets('Back is a round 60+ button at the picture corner', (
      tester,
    ) async {
      var backs = 0;
      await pumpWith(tester, onBack: () => backs++);
      final button = find.byType(MomentsRoundIconButton);
      final size = tester.getSize(button);
      expect(size.width, greaterThanOrEqualTo(60));
      expect(size.height, greaterThanOrEqualTo(60));
      expect(tester.getTopLeft(button).dx, lessThan(32));
      await tester.tap(button);
      expect(backs, 1);
    });

    testWidgets('no Back button unless asked for', (tester) async {
      await pumpWith(tester);
      expect(find.byType(MomentsRoundIconButton), findsNothing);
    });
  });

  testWidgets('cornerActions sit at the picture bottom-end corner', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        Directionality(
          textDirection: direction,
          child: MaterialApp(
            builder: (context, child) =>
                Directionality(textDirection: direction, child: child!),
            theme: gmBuildMomentsTheme(
              highContrast: false,
              area: GmMomentsArea.player,
            ),
            home: MomentsSceneLayout(
              scene: momentsHomeScene,
              cornerActions: [
                MomentsRoundIconButton(
                  icon: GmMIcon.pause,
                  label: 'Take a break',
                  onTap: () {},
                ),
              ],
              children: [MomentsPrimaryButton(label: 'First', onTap: () {})],
            ),
          ),
        ),
      );
      await tester.pump();
      final button = tester.getRect(find.byType(MomentsRoundIconButton));
      final picture = tester.getRect(_scene);
      expect(button.bottom, lessThanOrEqualTo(picture.bottom));
      expect(button.bottom, greaterThan(picture.bottom - 2 * gmMBoxInset - 1));
      if (direction == TextDirection.ltr) {
        expect(button.right, picture.right - gmMBoxInset);
      } else {
        expect(button.left, picture.left + gmMBoxInset);
      }
      expect(tester.takeException(), isNull);
    }
  });
}
