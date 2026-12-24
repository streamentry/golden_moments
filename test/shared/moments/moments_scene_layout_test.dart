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
  bool foil = false,
  double statusBar = 0,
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
        padding: EdgeInsets.only(top: statusBar),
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
              foil: foil,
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
  (w) => w is MomentsSceneImage && w.image == momentsHomeScene,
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

  testWidgets('the picture is blurred under the status bar, most at the top', (
    tester,
  ) async {
    await _pump(tester, statusBar: 54);
    final blur = find.descendant(
      of: find.byType(MomentsSceneLayout),
      matching: find.byType(MomentsTopBlur),
    );
    expect(blur, findsOneWidget);
    final bands = find.descendant(
      of: blur,
      matching: find.byType(BackdropFilter),
    );
    expect(bands, findsNWidgets(gmMSceneBlurBands));
    expect(tester.getRect(bands.first).top, 0);
    expect(
      tester.getRect(bands.last).bottom,
      closeTo(54 * gmMSceneBlurReach, 0.5),
    );
    expect(momentsTopBlurSigma(0), gmMSceneBlurSigma);
    for (var i = 1; i < gmMSceneBlurBands; i++) {
      expect(momentsTopBlurSigma(i), lessThan(momentsTopBlurSigma(i - 1)));
    }
    expect(momentsTopBlurSigma(gmMSceneBlurBands - 1), greaterThan(0));
  });

  testWidgets('without a status bar nothing is blurred', (tester) async {
    await _pump(tester);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('a scene-fade shade lies over the top of the picture', (
    tester,
  ) async {
    await _pump(tester);
    final shades = tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(MomentsSceneLayout),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).gradient is LinearGradient,
        ),
      ),
    );
    final gradient =
        (shades.single.decoration as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors.first.a, closeTo(gmMSceneShadeOpacity, 0.01));
    expect(gradient.colors.last.a, 0);
  });

  testWidgets('the shade is even under the status bar, then ends 44 below', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(padding: EdgeInsets.only(top: 56)),
          child: Stack(children: [MomentsTopShade()]),
        ),
      ),
    );
    final box = find.descendant(
      of: find.byType(MomentsTopShade),
      matching: find.byType(DecoratedBox),
    );
    expect(tester.getSize(box).height, 100);
    final gradient =
        (tester.widget<DecoratedBox>(box).decoration as BoxDecoration).gradient!
            as LinearGradient;
    expect(gradient.stops, [0, closeTo(0.56, 0.001), 1]);
    expect(gradient.colors[1], gradient.colors[0]);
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
          if (size.width > size.height && size.shortestSide >= 600) {
            // iPad on its side: the picture is the start half, full height.
            expect(picture.width, size.width / 2);
            expect(picture.height, size.height);
          } else {
            expect(picture.width, size.width);
            expect(
              picture.height,
              greaterThanOrEqualTo(size.height * momentsSceneMinFraction - 0.5),
            );
          }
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

    testWidgets('iPad upright: the content is 560 wide and centred', (
      tester,
    ) async {
      await _pump(tester, size: const Size(820, 1180));
      final sheet = tester.getRect(find.byType(MomentsSheet));
      expect(sheet.width, gmMTabletSheetWidth);
      expect(sheet.center.dx, closeTo(410, 1));
      // Docked at the bottom, the picture fills the whole screen behind it.
      expect(sheet.bottom, greaterThan(1180 - 40));
      expect(tester.getRect(_scene), const Rect.fromLTWH(0, 0, 820, 1180));
      final button = tester.getRect(find.byType(MomentsOutlineButton));
      expect(button.width, gmMTabletSheetWidth - 2 * gmMSheetInset);
    });

    testWidgets('iPad on its side: picture left half, content right half', (
      tester,
    ) async {
      await _pump(tester, size: const Size(1180, 820));
      final picture = tester.getRect(_scene);
      expect(picture, const Rect.fromLTWH(0, 0, 590, 820));
      final button = tester.getRect(find.byType(MomentsOutlineButton));
      expect(button.width, lessThanOrEqualTo(gmMTabletSideColumn));
      expect(button.left, greaterThanOrEqualTo(590));
      expect(button.center.dx, closeTo(590 + 295, 1));
      // The column is centred in the half, top to bottom.
      final content = tester.getRect(find.byKey(_content));
      final last = button;
      expect(
        (content.top + last.bottom) / 2,
        closeTo(410, 20),
        reason: 'the column is centred vertically',
      );
    });

    testWidgets('a Split View window 507 wide keeps the phone layout', (
      tester,
    ) async {
      await _pump(tester, size: const Size(507, 1180));
      expect(tester.getRect(_scene).width, 507);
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
            topAction: onBack == null
                ? null
                : MomentsExitButton(
                    label: 'Home',
                    icon: GmMIcon.home,
                    onTap: onBack,
                  ),
            children: [MomentsPrimaryButton(label: 'First', onTap: () {})],
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('fit and paper colour reach the picture', (tester) async {
      await pumpWith(tester);
      expect(tester.widget<MomentsSceneImage>(_scene).fit, BoxFit.contain);
      final behind = tester.widget<DecoratedBox>(
        find.ancestor(of: _scene, matching: find.byType(DecoratedBox)).first,
      );
      expect(
        (behind.decoration as BoxDecoration).color,
        gmMPlayerTextSecondary,
      );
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

    testWidgets('the way out is a labelled 56+ button at the corner', (
      tester,
    ) async {
      var backs = 0;
      await pumpWith(tester, onBack: () => backs++);
      final button = find.byType(MomentsSecondaryButton);
      final size = tester.getSize(button);
      expect(size.height, greaterThanOrEqualTo(gmTargetPrimary));
      expect(find.text('Home'), findsOneWidget);
      expect(tester.getTopLeft(button).dx, lessThan(32));
      await tester.tap(button);
      expect(backs, 1);
    });

    testWidgets('no way out unless asked for', (tester) async {
      await pumpWith(tester);
      expect(find.byType(MomentsExitButton), findsNothing);
    });
  });

  testWidgets('topAction sits at the picture top-start corner', (tester) async {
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
              topAction: MomentsSecondaryButton(
                icon: GmMIcon.pause,
                label: 'Take a break',
                onTap: () {},
              ),
              children: [MomentsPrimaryButton(label: 'First', onTap: () {})],
            ),
          ),
        ),
      );
      await tester.pump();
      final button = tester.getRect(find.byType(MomentsSecondaryButton));
      final picture = tester.getRect(_scene);
      expect(button.top, picture.top + gmMBoxInset);
      if (direction == TextDirection.ltr) {
        expect(button.left, picture.left + gmMBoxInset);
      } else {
        expect(button.right, picture.right - gmMBoxInset);
      }
      expect(tester.takeException(), isNull);
    }
  });

  group('foil of a scene with sound and movement', () {
    List<MomentsFoilPainter> painters(WidgetTester tester) => [
      for (final e in find.byType(CustomPaint).evaluate())
        if ((e.widget as CustomPaint).foregroundPainter ??
                (e.widget as CustomPaint).painter
            case final MomentsFoilPainter p)
          p,
    ];

    testWidgets('none by default', (tester) async {
      await _pump(tester);
      expect(painters(tester), isEmpty);
    });

    testWidgets('phone: on the picture, fading in towards its bottom', (
      tester,
    ) async {
      await _pump(tester, foil: true);
      expect(painters(tester).single.fade, MomentsFoilFade.toBottom);
    });

    testWidgets('iPad upright: on the sheet', (tester) async {
      await _pump(tester, size: const Size(820, 1180), foil: true);
      final p = painters(tester).single;
      expect(p.fade, MomentsFoilFade.none);
      expect(p.line, isFalse);
    });

    testWidgets('iPad on its side: a line on the seam, fading at both ends', (
      tester,
    ) async {
      await _pump(tester, size: const Size(1180, 820), foil: true);
      final p = painters(tester).single;
      expect(p.line, isTrue);
      expect(p.fade, MomentsFoilFade.ends);
      // The line runs the screen's full height and sits on the seam; with
      // no height it was never painted (QA 2026-12-14).
      final seam = tester.getRect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is MomentsFoilPainter,
        ),
      );
      expect(seam.height, 820);
      expect(seam.width, gmMStrokeFoil * 2);
      expect(seam.center.dx, closeTo(1180 / 2, gmMStrokeFoil * 2));
    });
  });
}
