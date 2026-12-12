import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_look_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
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

final _calls = <String>[];

// Garden: sunflower, tulip, rose, daisies, …
final List<ActivityPicture> _pictures = momentsThemes.first.pictures
    .take(3)
    .toList();

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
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
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: gmBuildMomentsTheme(
          highContrast: false,
          area: GmMomentsArea.player,
        ),
        home: MomentsLookView(
          themeName: 'In the garden',
          themeShortName: 'garden',
          themeScene: _cover,
          pictures: _pictures,
          onBack: () => _calls.add('back'),
          onChooseAnother: () => _calls.add('another'),
          onGoHome: () => _calls.add('home'),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _toEnd(WidgetTester tester) async {
  for (var i = 0; i < _pictures.length; i++) {
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pump();
  }
}

bool _previousEnabled(WidgetTester tester) {
  final node = tester.getSemantics(find.bySemanticsLabel('Previous'));
  return node.flagsCollection.isEnabled != Tristate.isFalse;
}

const _cover = AssetImage('assets/images/moments/scene_home.jpg');

void main() {
  setUpAll(_loadMomentsFonts);
  setUp(_calls.clear);

  testWidgets('shows the count line, the idea and Previous and Next', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('In the garden · 1 of 3'), findsOneWidget);
    expect(find.text('Conversation idea'), findsOneWidget);
    expect(
      find.text('Ask: “What do you like about this picture?”'),
      findsOneWidget,
    );
    expect(find.text('Previous'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    // One filled action, and it is Next.
    expect(find.byType(MomentsPrimaryButton), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MomentsPrimaryButton),
        matching: find.text('Next'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Next and Previous move; Previous is disabled at the first '
      'picture', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(_previousEnabled(tester), isFalse);
    await tester.tap(find.text('Previous'));
    await tester.pump();
    expect(find.text('In the garden · 1 of 3'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.text('In the garden · 2 of 3'), findsOneWidget);
    expect(find.text('Ask: “What catches your eye?”'), findsOneWidget);
    expect(_previousEnabled(tester), isTrue);

    await tester.tap(find.text('Previous'));
    await tester.pump();
    expect(find.text('In the garden · 1 of 3'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the idea rotates with the picture', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(
      find.text(
        'Ask: “Would you like to talk about this, or look at another '
        'picture?”',
      ),
      findsOneWidget,
    );
  });

  testWidgets('swiping left goes on and swiping right goes back', (
    tester,
  ) async {
    await _pump(tester);
    final swipeArea = find.byType(MomentsSceneLayout);
    await tester.fling(swipeArea, const Offset(-300, 0), 800);
    await tester.pump();
    expect(find.text('In the garden · 2 of 3'), findsOneWidget);
    await tester.fling(swipeArea, const Offset(300, 0), 800);
    await tester.pump();
    expect(find.text('In the garden · 1 of 3'), findsOneWidget);
    // Swiping right on the first picture stays on it.
    await tester.fling(swipeArea, const Offset(300, 0), 800);
    await tester.pump();
    expect(find.text('In the garden · 1 of 3'), findsOneWidget);
  });

  testWidgets('Hide folds the idea and Show opens it again', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Hide'));
    await tester.pump();
    expect(
      find.text('Ask: “What do you like about this picture?”'),
      findsNothing,
    );
    expect(find.text('Show'), findsOneWidget);
    // It stays folded on the next picture.
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.text('Ask: “What catches your eye?”'), findsNothing);
    await tester.tap(find.text('Show'));
    await tester.pump();
    expect(find.text('Ask: “What catches your eye?”'), findsOneWidget);
  });

  testWidgets('the picture is named for VoiceOver and Back is a button', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(find.bySemanticsLabel('Sunflower'), findsOneWidget);
    final back = tester.getSemantics(find.bySemanticsLabel('Back'));
    expect(back.flagsCollection.isButton, isTrue);
    expect(
      tester.getSize(find.byType(MomentsRoundIconButton)).shortestSide,
      greaterThanOrEqualTo(60),
    );
    await tester.tap(find.byType(MomentsRoundIconButton));
    expect(_calls, ['back']);
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.bySemanticsLabel('Red tulip'), findsOneWidget);
    handle.dispose();
  });

  group('end of the theme', () {
    testWidgets('shows the title and the three actions, no score', (
      tester,
    ) async {
      await _pump(tester);
      await _toEnd(tester);
      expect(find.text('That’s all the garden pictures.'), findsOneWidget);
      expect(find.text('Look again'), findsOneWidget);
      expect(find.text('Choose another theme'), findsOneWidget);
      expect(find.text('Go home'), findsOneWidget);
      expect(find.text('Next'), findsNothing);
      expect(find.textContaining(' of 3'), findsNothing);
      expect(find.byType(MomentsPrimaryButton), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MomentsPrimaryButton),
          matching: find.text('Look again'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the end shows the theme cover instead of the picture', (
      tester,
    ) async {
      await _pump(tester);
      ImageProvider? scene() => tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((w) => w.decoration)
          .whereType<BoxDecoration>()
          .map((d) => d.image)
          .whereType<DecorationImage>()
          .map((i) => i.image)
          .first;
      expect(scene(), isNot(_cover));
      await _toEnd(tester);
      expect(scene(), _cover);
    });

    testWidgets('Look again returns to the first picture', (tester) async {
      await _pump(tester);
      await _toEnd(tester);
      await tester.tap(find.text('Look again'));
      await tester.pump();
      expect(find.text('In the garden · 1 of 3'), findsOneWidget);
      expect(find.text('That’s all the garden pictures.'), findsNothing);
    });

    testWidgets('the other two actions call back', (tester) async {
      await _pump(tester);
      await _toEnd(tester);
      await tester.tap(find.text('Choose another theme'));
      await tester.tap(find.text('Go home'));
      expect(_calls, ['another', 'home']);
    });
  });

  testWidgets('Vietnamese copy is used in Vietnamese', (tester) async {
    await _pump(tester, locale: const Locale('vi'));
    expect(find.text('In the garden · 1 trên 3'), findsOneWidget);
    await _toEndVi(tester);
    expect(find.text('Đã xem hết ảnh garden.'), findsOneWidget);
    expect(find.text('Xem lại'), findsOneWidget);
    expect(find.text('Chọn chủ đề khác'), findsOneWidget);
  });

  testWidgets('at 100% Previous and Next sit side by side; at 200% they '
      'stack with Next on top', (tester) async {
    await _pump(tester);
    expect(
      tester.getCenter(find.text('Previous')).dy,
      closeTo(tester.getCenter(find.text('Next')).dy, 12),
    );
    await _pump(tester, textScale: 2);
    await tester.scrollUntilVisible(
      find.text('Previous'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.getTopLeft(find.text('Next')).dy,
      lessThan(tester.getTopLeft(find.text('Previous')).dy),
    );
  });

  group('on an iPad', () {
    testWidgets('upright: the 560 sheet is centred under the picture', (
      tester,
    ) async {
      await _pump(tester, size: const Size(820, 1180));
      final next = tester.getRect(find.byType(MomentsPrimaryButton));
      final prompt = tester.getRect(find.byType(MomentsPromptBox));
      expect(prompt.width, lessThanOrEqualTo(gmMTabletSheetWidth));
      expect(prompt.center.dx, closeTo(410, 1));
      expect(next.center.dx, greaterThan(410));
      final back = tester.getRect(find.byType(MomentsRoundIconButton));
      expect(back.left, lessThan(40));
      // A 560 sheet docked at the bottom centre; the picture above it.
      final sheet = tester.getRect(find.byType(MomentsSheet));
      expect(sheet.width, gmMTabletSheetWidth);
      expect(sheet.center.dx, closeTo(410, 1));
      expect(sheet.bottom, greaterThan(1180 - 40));
      expect(back.bottom, lessThan(sheet.top));
    });

    testWidgets('on its side: picture left, the same content right', (
      tester,
    ) async {
      await _pump(tester, size: const Size(1180, 820));
      final back = tester.getRect(find.byType(MomentsRoundIconButton));
      expect(back.left, lessThan(40));
      expect(back.right, lessThan(590));
      final prompt = tester.getRect(find.byType(MomentsPromptBox));
      expect(prompt.left, greaterThanOrEqualTo(590));
      expect(prompt.width, lessThanOrEqualTo(gmMTabletSideColumn));
      // Same order as on a phone: count, idea, then Previous and Next.
      final count = tester.getRect(find.textContaining('1 of 3'));
      final previous = tester.getRect(find.text('Previous'));
      expect(count.top, lessThan(prompt.top));
      expect(previous.top, greaterThan(prompt.bottom));
      // Next works from the right half.
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.textContaining('2 of 3'), findsOneWidget);
    });

    for (final size in const [
      Size(1024, 1366),
      Size(1366, 1024),
      Size(507, 1180),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('$size at ${scale * 100}% text, picture and end', (
          tester,
        ) async {
          await _pump(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          await _toEnd(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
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
        testWidgets('$size at ${scale * 100}% text, picture and end', (
          tester,
        ) async {
          await _pump(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          await tester.scrollUntilVisible(
            find.text('Next'),
            100,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Next').hitTestable(), findsOneWidget);
          await _toEnd(tester);
          expect(tester.takeException(), isNull);
          await tester.scrollUntilVisible(
            find.text('Go home'),
            100,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Go home').hitTestable(), findsOneWidget);
        });
      }
    }

    testWidgets('Vietnamese at 200% on the smallest phone', (tester) async {
      await _pump(
        tester,
        size: const Size(320, 568),
        textScale: 2,
        locale: const Locale('vi'),
      );
      expect(tester.takeException(), isNull);
    });
  });
}

Future<void> _toEndVi(WidgetTester tester) async {
  for (var i = 0; i < _pictures.length; i++) {
    await tester.tap(find.text('Hình sau'));
    await tester.pump();
  }
}
