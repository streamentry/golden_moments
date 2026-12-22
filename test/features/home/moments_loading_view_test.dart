import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_first_run_page.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/features/home/presentation/moments_loading_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../gentle_activities/moments_carer_harness.dart';

const _phone = Size(402, 874);
const _ipadPortrait = Size(834, 1194);
const _ipadLandscape = Size(1194, 834);

/// A 1 x 1 PNG, to stand for a scene picture.
final Uint8List _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhf'
  'DwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// Pumps [home] once, without settling: the loading dots never stop.
Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  Size size = _phone,
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider<HighContrastSetting?>.value(
      value: HighContrastSetting(),
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: gmBuildMomentsTheme(
            highContrast: false,
            area: GmMomentsArea.carer,
          ),
          home: home,
        ),
      ),
    ),
  );
  await tester.pump();
}

List<double> _dotOpacities(WidgetTester tester) => [
  for (var i = 0; i < 3; i++)
    tester
        .widget<Opacity>(find.byKey(ValueKey('moments-pulse-dot-$i')))
        .opacity,
];

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('loading screen', () {
    testWidgets('shows the name, the line and three dots', (tester) async {
      await _pump(tester, const MomentsLoadingView());
      expect(find.text('Golden Moments'), findsOneWidget);
      expect(find.text('Getting today ready'), findsOneWidget);
      expect(find.byType(MomentsPulseDots), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(ValueKey('moments-pulse-dot-$i')), findsOneWidget);
      }
      // No spinner, no percentage.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets('the dots pulse in turn: 1, .55, .25 at rest', (tester) async {
      await _pump(tester, const MomentsLoadingView());
      expect(_dotOpacities(tester), [1, 0.55, 0.25]);
      // A third of the loop on, the lead has moved one dot along.
      await tester.pump(const Duration(milliseconds: gmMPulseLoopMs ~/ 3));
      final moved = _dotOpacities(tester);
      expect(moved[1], closeTo(1, 0.02));
      expect(moved[0], closeTo(0.25, 0.02));
      expect(moved[2], closeTo(0.55, 0.02));
      // Every opacity stays between the lowest and the highest level.
      await tester.pump(const Duration(milliseconds: 123));
      for (final o in _dotOpacities(tester)) {
        expect(o, inInclusiveRange(0.25, 1));
      }
    });

    testWidgets('with Reduce Motion the dots stay still', (tester) async {
      await _pump(tester, const MomentsLoadingView(), reduceMotion: true);
      expect(_dotOpacities(tester), [1, 0.55, 0.25]);
      await tester.pump(const Duration(milliseconds: 700));
      expect(_dotOpacities(tester), [1, 0.55, 0.25]);
      // Nothing is scheduled, so the tree settles at once.
      await tester.pumpAndSettle();
    });

    testWidgets('reads one line, and the dots are not read', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, const MomentsLoadingView());
      expect(
        find.bySemanticsLabel('Golden Moments. Getting today ready.'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Getting today ready')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('Golden Moments')), findsOneWidget);
      handle.dispose();
    });

    for (final (name, size, mark, bottom) in [
      ('iPhone', _phone, gmMLoadingMarkPhone, gmMLoadingNameBottomPhone),
      (
        'iPad portrait',
        _ipadPortrait,
        gmMLoadingMarkTabletPortrait,
        gmMLoadingNameBottomTabletPortrait,
      ),
      (
        'iPad landscape',
        _ipadLandscape,
        gmMLoadingMarkTabletLandscape,
        gmMLoadingNameBottomTabletLandscape,
      ),
    ]) {
      testWidgets('mark size and pinned name on $name', (tester) async {
        await _pump(tester, const MomentsLoadingView(), size: size);
        final markFinder = find.byWidgetPredicate(
          (w) => w is Image && w.image == momentsMark,
        );
        expect(tester.getSize(markFinder), Size.square(mark));
        // The name ends `bottom` above the screen's edge, where the native
        // launch screen pins it; the dots hang below it, in the middle.
        final title = tester.getRect(find.text('Golden Moments'));
        expect(size.height - title.bottom, bottom);
        final dots = tester.getRect(find.byType(MomentsPulseDots));
        expect(dots.top, greaterThan(title.bottom));
        expect(dots.center.dx, closeTo(size.width / 2, 0.5));
        expect(tester.getCenter(markFinder).dx, closeTo(size.width / 2, 0.5));
      });
    }

    testWidgets('the name is larger on iPad', (tester) async {
      await _pump(tester, const MomentsLoadingView(), size: _ipadPortrait);
      final title = tester.widget<Text>(find.text('Golden Moments'));
      expect(title.style?.fontSize, gmMTabletDisplaySize);
      final line = tester.widget<Text>(find.text('Getting today ready'));
      expect(line.style?.fontSize, gmMTabletBodySize);
    });

    for (final size in [const Size(320, 568), _phone, _ipadPortrait]) {
      testWidgets('text at 200% does not overflow at $size', (tester) async {
        await _pump(
          tester,
          const MomentsLoadingView(),
          size: size,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Golden Moments'), findsOneWidget);
        final text = tester.getRect(find.text('Getting today ready'));
        expect(text.left, greaterThanOrEqualTo(0));
        expect(text.right, lessThanOrEqualTo(size.width));
        expect(text.top, greaterThanOrEqualTo(0));
      });
    }
  });

  group('the gate', () {
    Widget gate({required bool ready}) => MomentsFirstRunGate(
      homeReady: ready,
      home: const Scaffold(body: Text('player home')),
      onStartPlaying: () {},
    );

    testWidgets('shows loading while the flag is read, then Home', (
      tester,
    ) async {
      await const MomentsFirstRunStore().markDone();
      await _pump(tester, gate(ready: true));
      // The flag read resolves on the next frame.
      await tester.pump();
      expect(find.text('player home'), findsOneWidget);
      expect(find.byType(MomentsLoadingView), findsNothing);
    });

    testWidgets('the sheet replaces the loading column once ready', (
      tester,
    ) async {
      await const MomentsFirstRunStore().markDone();
      await _pump(tester, gate(ready: false));
      await tester.pump();
      await tester.pump();
      expect(find.byType(MomentsLoadingView), findsOneWidget);
      expect(find.text('Getting today ready'), findsOneWidget);
      expect(find.text('player home'), findsNothing);

      await _pump(tester, gate(ready: true));
      await tester.pump();
      expect(find.text('player home'), findsOneWidget);
      expect(find.byType(MomentsLoadingView), findsNothing);
      expect(find.text('Getting today ready'), findsNothing);
    });
  });

  group('Home rising over the loading scene', () {
    Widget home({required bool riseIn}) => MomentsHomeView(
      riseIn: riseIn,
      now: DateTime(2026, 12, 13, 14),
      onStart: () {},
      onPicturePairs: () {},
      onLookTogether: () {},
      onDailyMoment: () {},
      onForCarers: () {},
    );

    testWidgets('the sheet slides up over a still scene', (tester) async {
      await _pump(tester, home(riseIn: true));
      final startAt = tester.getTopLeft(find.text('Start'));
      final scene = tester.getRect(find.byType(MomentsSceneImage));
      await tester.pump(const Duration(milliseconds: 50));
      final during = tester.getTopLeft(find.text('Start'));
      expect(during.dy, lessThan(startAt.dy));
      await tester.pumpAndSettle();
      final end = tester.getTopLeft(find.text('Start'));
      expect(end.dy, lessThan(during.dy));
      // The picture did not move or change size.
      expect(tester.getRect(find.byType(MomentsSceneImage)), scene);
    });

    testWidgets('with Reduce Motion it is in place at once', (tester) async {
      await _pump(tester, home(riseIn: false));
      final settled = tester.getTopLeft(find.text('Start'));
      await _pump(tester, home(riseIn: true), reduceMotion: true);
      expect(tester.getTopLeft(find.text('Start')), settled);
    });

    testWidgets('the scene sits where the loading scene sits', (tester) async {
      await _pump(tester, const MomentsLoadingView());
      final loading = tester.getRect(find.byType(MomentsSceneImage));
      final loadingImage = tester.widget<Image>(
        find.descendant(
          of: find.byType(MomentsSceneImage),
          matching: find.byType(Image),
        ),
      );
      await _pump(tester, home(riseIn: true));
      await tester.pumpAndSettle();
      final homeImage = tester.widget<Image>(
        find.descendant(
          of: find.byType(MomentsSceneImage),
          matching: find.byType(Image),
        ),
      );
      expect(tester.getRect(find.byType(MomentsSceneImage)), loading);
      expect(homeImage.image, loadingImage.image);
      expect(homeImage.fit, loadingImage.fit);
      expect(homeImage.alignment, loadingImage.alignment);
    });
  });

  group('scene placeholder', () {
    testWidgets('green paper and dots, then the picture fades in', (
      tester,
    ) async {
      final image = MemoryImage(Uint8List.fromList(_pixel));
      await _pump(tester, MomentsSceneImage(image: image));
      // Not decoded yet: paper and dots, no picture showing.
      expect(find.byType(MomentsPulseDots), findsOneWidget);
      final paper = find.descendant(
        of: find.byType(MomentsSceneImage),
        matching: find.byType(ColoredBox),
      );
      expect(paper, findsWidgets);
      final scheme = Theme.of(tester.element(find.byType(MomentsSceneImage)));
      expect(
        tester.widget<ColoredBox>(paper.first).color,
        scheme.colorScheme.surfaceContainerLowest,
      );

      // The picture decodes; it fades in over 200 ms, then the paper goes.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
      expect(find.byType(MomentsPulseDots), findsOneWidget);
      await tester.pump(const Duration(milliseconds: gmMDurationTransition));
      await tester.pumpAndSettle();
      expect(find.byType(MomentsPulseDots), findsNothing);
    });

    testWidgets('a picture already decoded shows at once, no paper', (
      tester,
    ) async {
      final image = MemoryImage(Uint8List.fromList(_pixel));
      await tester.runAsync(() async {
        final stream = image.resolve(ImageConfiguration.empty);
        final done = Completer<void>();
        stream.addListener(ImageStreamListener((_, _) => done.complete()));
        await done.future;
      });
      await _pump(tester, MomentsSceneImage(image: image));
      expect(find.byType(MomentsPulseDots), findsNothing);
    });

    testWidgets('with Reduce Motion the picture appears without a fade', (
      tester,
    ) async {
      final image = MemoryImage(Uint8List.fromList(_pixel));
      await _pump(tester, MomentsSceneImage(image: image), reduceMotion: true);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
      expect(find.byType(MomentsPulseDots), findsNothing);
    });
  });
}
