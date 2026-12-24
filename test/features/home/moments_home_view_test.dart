import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
  DateTime? now,
  HighContrastSetting? contrast,
  int? todayRound,
  String Function(AppLocalizations)? todayTitle,
  ImageProvider scene = momentsHomeScene,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider<HighContrastSetting?>.value(
      value: contrast,
      child: MediaQuery(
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
            area: GmMomentsArea.carer,
          ),
          home: MomentsHomeView(
            scene: scene,
            todayTitle: todayTitle,
            now: now ?? DateTime(2026, 12, 12, 15),
            onStart: () => _calls.add('start'),
            onPicturePairs: () => _calls.add('pairs'),
            onLookTogether: () => _calls.add('look'),
            onDailyMoment: () => _calls.add('daily'),
            onForCarers: () => _calls.add('carers'),
            todayRound: todayRound,
            onContinue: todayRound == null
                ? null
                : () => _calls.add('continue'),
            onStartAgain: todayRound == null ? null : () => _calls.add('again'),
          ),
        ),
      ),
    ),
  );
  // The scene image decodes off the test clock; layout does not wait on it.
  await tester.pump();
}

void main() {
  setUpAll(_loadMomentsFonts);
  setUp(_calls.clear);

  testWidgets('shows one Start, the three activities and the carer chip', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Picture pairs'), findsOneWidget);
    expect(find.text('Look together'), findsOneWidget);
    expect(find.text('Daily moment'), findsOneWidget);
    expect(find.text('For carers'), findsOneWidget);
    expect(find.byType(MomentsPrimaryButton), findsOneWidget);
  });

  testWidgets('each control calls its own action', (tester) async {
    await _pump(tester);
    for (final label in [
      'Start',
      'Picture pairs',
      'Look together',
      'Daily moment',
      'For carers',
    ]) {
      await tester.tap(find.text(label));
    }
    expect(_calls, ['start', 'pairs', 'look', 'daily', 'carers']);
  });

  testWidgets('shows the picture it is given behind the sheet', (tester) async {
    const corner = AssetImage(
      'assets/images/scenes/garden-cottage_corner1.webp',
    );
    await _pump(tester, scene: corner);
    final images = tester.widgetList<Image>(find.byType(Image));
    expect(images.map((i) => i.image), contains(corner));
    expect(images.map((i) => i.image), isNot(contains(momentsHomeScene)));
  });

  testWidgets('the greeting follows the time of day', (tester) async {
    final cases = {
      7: 'Good morning · Today',
      15: 'Good afternoon · Today',
      20: 'Good evening · Today',
      2: 'Good evening · Today',
    };
    for (final MapEntry(key: hour, value: text) in cases.entries) {
      await _pump(tester, now: DateTime(2026, 12, 12, hour));
      expect(find.text(text), findsOneWidget, reason: 'hour $hour');
    }
  });

  testWidgets('Vietnamese copy is used in Vietnamese', (tester) async {
    await _pump(tester, locale: const Locale('vi'));
    expect(find.text('Bắt đầu'), findsOneWidget);
    expect(find.text('Ghép tranh'), findsOneWidget);
    expect(find.text('Cho người chăm sóc'), findsOneWidget);
  });

  testWidgets('the scene is decorative and the greeting is a heading', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    final image = find.byWidgetPredicate(
      (w) => w is Image && w.image == momentsHomeScene,
    );
    expect(image, findsOneWidget);
    expect(
      find.ancestor(of: image, matching: find.byType(ExcludeSemantics)),
      findsWidgets,
    );
    expect(
      tester.getSemantics(find.text('Good afternoon · Today')),
      matchesSemantics(
        isHeader: true,
        label:
            'Good afternoon · Today\nSimple activities to enjoy '
            'together',
      ),
    );
    handle.dispose();
  });

  testWidgets('the player area follows the high-contrast setting', (
    tester,
  ) async {
    final contrast = HighContrastSetting()..set(enabled: true);
    await _pump(tester, contrast: contrast);
    final sheet = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(MomentsSheet),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((sheet.decoration as BoxDecoration).color, gmMPlayerSheetHc);
  });

  group('fits every screen', () {
    for (final size in const [
      Size(320, 568),
      Size(390, 844),
      Size(820, 1180),
      Size(1180, 820),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('$size at ${scale * 100}% text', (tester) async {
          await _pump(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          // Everything stays reachable, by scrolling if it must.
          await tester.scrollUntilVisible(
            find.text('Look together'),
            100,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Look together').hitTestable(), findsOneWidget);
        });
      }
    }

    testWidgets('iPad upright: a 560 wide sheet, centred at the bottom', (
      tester,
    ) async {
      await _pump(tester, size: const Size(820, 1180));
      final sheet = tester.getRect(find.byType(MomentsSheet));
      expect(sheet.width, gmMTabletSheetWidth);
      expect(sheet.center.dx, closeTo(410, 1));
      expect(sheet.bottom, greaterThan(1180 - 40));
      // The scene fills the whole screen behind it.
      expect(tester.getSize(find.byType(Image)), const Size(820, 1180));
    });

    testWidgets('iPad on its side: the scene left, the content right', (
      tester,
    ) async {
      await _pump(tester, size: const Size(1180, 820));
      expect(find.byType(MomentsSheet), findsNothing);
      final scene = tester.getRect(find.byType(Image));
      expect(scene, const Rect.fromLTWH(0, 0, 590, 820));
      final start = tester.getRect(find.byType(MomentsPrimaryButton));
      expect(start.left, greaterThanOrEqualTo(590));
      expect(start.width, lessThanOrEqualTo(gmMTabletSideColumn));
      expect(start.center.dx, closeTo(590 + 295, 1));
      // For carers stays at the top end, the activities under Start.
      final carers = tester.getRect(find.text('For carers'));
      expect(carers.right, greaterThan(1100));
      expect(carers.top, lessThan(80));
      final pairs = tester.getRect(find.text('Picture pairs'));
      expect(pairs.top, greaterThan(start.bottom));
      expect(tester.takeException(), isNull);
    });

    testWidgets('iPad on its side: the block is centred in the right half', (
      tester,
    ) async {
      await _pump(tester, size: const Size(1180, 820));
      final tiles = tester.getRect(find.text('Look together')).bottom;
      // Roughly the same room above the greeting and below the tiles.
      final greeting = tester.getRect(find.textContaining('Good afternoon'));
      final above = greeting.top;
      final below = 820 - tiles;
      expect((above - below).abs(), lessThan(60));
      // For carers stays at the top end.
      expect(tester.getRect(find.text('For carers')).top, lessThan(80));
    });

    testWidgets('a phone shows the whole picture at the top, as wide as the '
        'screen', (tester) async {
      await _pump(tester);
      expect(
        tester.getRect(find.byType(Image)),
        const Rect.fromLTWH(0, 0, 390, 585),
      );
    });

    testWidgets('a phone: two equal tiles, Daily moment a row under them', (
      tester,
    ) async {
      await _pump(tester, locale: const Locale('de'));
      final tiles = find.byType(MomentsActivityTile);
      expect(tiles, findsNWidgets(2));
      expect(tester.getSize(tiles.first), tester.getSize(tiles.last));
      final row = tester.getRect(find.byType(MomentsActivityRow));
      expect(row.top, greaterThan(tester.getRect(tiles.first).bottom));
      expect(row.height, closeTo(78, 1));
    });

    testWidgets('an iPad: three equal tiles in a row', (tester) async {
      await _pump(tester, size: const Size(834, 1210));
      final tiles = find.byType(MomentsActivityTile);
      expect(tiles, findsNWidgets(3));
      expect(find.byType(MomentsActivityRow), findsNothing);
      expect(tester.getRect(tiles.at(0)).top, tester.getRect(tiles.at(2)).top);
      expect(tester.getSize(tiles.at(0)), tester.getSize(tiles.at(2)));
    });

    testWidgets('large text: one above the other', (tester) async {
      await _pump(tester, textScale: 2);
      final tiles = find.byType(MomentsActivityTile);
      expect(
        tester.getRect(tiles.last).top,
        greaterThan(tester.getRect(tiles.first).bottom),
      );
    });

    testWidgets('a phone keeps the 390 wide phone sheet', (tester) async {
      await _pump(tester);
      expect(tester.getRect(find.byType(MomentsSheet)).width, 390 - 16);
    });

    for (final size in const [
      Size(1024, 1366),
      Size(1366, 1024),
      Size(507, 1180),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('$size at ${scale * 100}% text has no overflow', (
          tester,
        ) async {
          await _pump(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          expect(find.text('For carers'), findsOneWidget);
        });
      }
    }

    testWidgets('on a phone at 100% nothing needs scrolling', (tester) async {
      await _pump(tester);
      expect(find.text('Look together').hitTestable(), findsOneWidget);
      expect(find.text('For carers').hitTestable(), findsOneWidget);
    });
  });

  group('an unfinished Today session', () {
    testWidgets('shows Continue, the round dots and Restart', (tester) async {
      await _pump(tester, todayRound: 2);
      expect(find.text('In the garden'), findsOneWidget);
      expect(find.text('Round 2 of 3'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Restart'), findsOneWidget);
      expect(find.text('Start'), findsNothing);
      // One gold button, and it is Continue.
      final row = tester.widget<MomentsButtonRow>(
        find.byType(MomentsButtonRow),
      );
      expect(
        [for (final b in row.buttons) (b.label, b.main)],
        [('Continue', true), ('Restart', false)],
      );
      expect(find.text('Picture pairs'), findsOneWidget);
      expect(find.text('Look together'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.tap(find.text('Restart'));
      expect(_calls, ['continue', 'again']);
    });

    testWidgets("names the theme of the session's scene", (tester) async {
      await _pump(
        tester,
        todayRound: 1,
        todayTitle: (l10n) => l10n.momentsThemeMusic,
      );
      expect(find.text('Music'), findsOneWidget);
      expect(find.text('In the garden'), findsNothing);
    });

    for (final round in [1, 2, 3]) {
      testWidgets('round $round fills $round of the three dots', (
        tester,
      ) async {
        await _pump(tester, todayRound: round);
        final dots = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: find.byType(MomentsRoundDots),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is DecoratedBox &&
                      w.decoration is BoxDecoration &&
                      (w.decoration as BoxDecoration).shape == BoxShape.circle,
                ),
              ),
            )
            .map((d) => (d.decoration as BoxDecoration).color != null)
            .toList();
        expect(dots, [for (var i = 0; i < 3; i++) i < round]);
      });
    }

    testWidgets('Start shows when nothing is saved', (tester) async {
      await _pump(tester);
      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
      expect(find.text('Restart'), findsNothing);
      expect(find.textContaining('Round'), findsNothing);
    });

    testWidgets('the dots are decoration; the words carry the meaning', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, todayRound: 2);
      expect(
        find.descendant(
          of: find.byType(MomentsRoundDots),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).shape == BoxShape.circle,
          ),
        ),
        findsNWidgets(3),
      );
      expect(find.bySemanticsLabel('Round 2 of 3'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('Vietnamese copy is used in Vietnamese', (tester) async {
      await _pump(tester, todayRound: 3, locale: const Locale('vi'));
      expect(find.text('Chơi tiếp'), findsOneWidget);
      expect(find.text('Chơi lại'), findsOneWidget);
      expect(find.text('Vòng 3 trên 3'), findsOneWidget);
    });

    for (final size in const [
      Size(320, 568),
      Size(375, 667),
      Size(390, 844),
      Size(820, 1180),
      Size(1180, 820),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('fits $size at ${scale * 100}% text', (tester) async {
          await _pump(tester, size: size, textScale: scale, todayRound: 2);
          expect(tester.takeException(), isNull);
          await tester.scrollUntilVisible(
            find.text('Look together'),
            100,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Look together').hitTestable(), findsOneWidget);
        });
      }
    }

    testWidgets('on a phone at 100% Continue is in view', (tester) async {
      await _pump(tester, todayRound: 1);
      expect(find.text('Continue').hitTestable(), findsOneWidget);
      expect(find.text('Look together').hitTestable(), findsOneWidget);
    });
  });
}
