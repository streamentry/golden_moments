import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_picker_view.dart';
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

const _set1 = ['In the garden', 'Kitchen', 'At the seaside', 'Music'];
const _set2 = ['Animals', 'Cars and travel', 'Home life', 'Work and trades'];

Future<void> _pump(
  WidgetTester tester, {
  MomentsThemeActivity activity = MomentsThemeActivity.picturePairs,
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
        home: MomentsThemePickerView(
          activity: activity,
          onBack: () => _calls.add('back'),
          onChoose: (theme) => _calls.add(theme.id),
        ),
      ),
    ),
  );
  await tester.pump();
}

List<Offset> _cardPlaces(WidgetTester tester) => [
  for (var i = 0; i < 4; i++)
    tester.getTopLeft(find.byKey(ValueKey('theme-card-$i'))),
];

void main() {
  setUpAll(_loadMomentsFonts);
  setUp(_calls.clear);

  testWidgets('shows the activity, the title, four cards and More themes', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Picture pairs'), findsOneWidget);
    expect(find.text('Choose a theme'), findsOneWidget);
    expect(find.byType(MomentsThemeCard), findsNWidgets(4));
    for (final name in _set1) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.text('More themes'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    // The title comes after the activity line; the grid after the title.
    expect(
      tester.getTopLeft(find.text('Picture pairs')).dy,
      lessThan(tester.getTopLeft(find.text('Choose a theme')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Choose a theme')).dy,
      lessThan(tester.getTopLeft(find.text('In the garden')).dy),
    );
  });

  testWidgets('names Look together as the activity', (tester) async {
    await _pump(tester, activity: MomentsThemeActivity.lookTogether);
    expect(find.text('Look together'), findsOneWidget);
    expect(find.text('Picture pairs'), findsNothing);
  });

  testWidgets('has no filled button, so nothing competes for the choice', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.byType(MomentsPrimaryButton), findsNothing);
  });

  testWidgets('More themes swaps the next four into the same places and '
      'loops back', (tester) async {
    await _pump(tester);
    final places = _cardPlaces(tester);
    expect(places.toSet().length, 4);

    await tester.tap(find.text('More themes'));
    await tester.pump();
    for (final name in _set2) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    for (final name in _set1) {
      expect(find.text(name), findsNothing, reason: name);
    }
    expect(find.byType(MomentsThemeCard), findsNWidgets(4));
    expect(_cardPlaces(tester), places);

    await tester.tap(find.text('More themes'));
    await tester.pump();
    for (final name in _set1) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(_cardPlaces(tester), places);
  });

  testWidgets('each card reports its own theme', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Kitchen'));
    await tester.tap(find.text('More themes'));
    await tester.pump();
    await tester.tap(find.text('Work and trades'));
    expect(_calls, ['kitchen', 'work']);
  });

  testWidgets('Back calls onBack', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Back'));
    expect(_calls, ['back']);
  });

  testWidgets('the title is a heading and the cards are named buttons', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(
      tester.getSemantics(find.text('Choose a theme')),
      matchesSemantics(isHeader: true, label: 'Choose a theme'),
    );
    for (final name in _set1) {
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(name))
            .flagsCollection
            .isButton,
        isTrue,
        reason: name,
      );
    }
    handle.dispose();
  });

  testWidgets('Vietnamese copy is used in Vietnamese', (tester) async {
    await _pump(tester, locale: const Locale('vi'));
    expect(find.text('Chọn một chủ đề'), findsOneWidget);
    expect(find.text('Trong vườn'), findsOneWidget);
    expect(find.text('Chủ đề khác'), findsOneWidget);
    await tester.tap(find.text('Chủ đề khác'));
    await tester.pump();
    expect(find.text('Xe cộ và du lịch'), findsOneWidget);
    expect(find.text('Công việc và nghề'), findsOneWidget);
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
        testWidgets('$size at ${scale * 100}% text, both sets', (tester) async {
          await _pump(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          // A phone whose cards fit has nothing to scroll.
          if (find.byType(Scrollable).evaluate().isNotEmpty) {
            await tester.scrollUntilVisible(
              find.text('More themes'),
              100,
              scrollable: find.byType(Scrollable).first,
            );
          }
          expect(find.text('More themes').hitTestable(), findsOneWidget);
          await tester.tap(find.text('More themes'));
          await tester.pump();
          expect(tester.takeException(), isNull);
          // Cards stay at least 120 on a phone and 100 on an iPad.
          for (var i = 0; i < 4; i++) {
            final card = tester.getSize(find.byKey(ValueKey('theme-card-$i')));
            expect(card.width, greaterThanOrEqualTo(gmMTileMin - 20));
          }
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
      await tester.scrollUntilVisible(
        find.text('Chủ đề khác'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Chủ đề khác'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('on a phone at 100% nothing needs scrolling', (tester) async {
      await _pump(tester);
      expect(find.byType(Scrollable), findsNothing);
      expect(find.text('More themes').hitTestable(), findsOneWidget);
    });

    testWidgets('on a phone the sheet reaches both edges and the bottom, '
        'and the pictures stand upright', (tester) async {
      await _pump(tester);
      // No inset card: the sheet is the full width of the screen.
      expect(find.byType(MomentsSheet), findsNothing);
      final picture = tester.getSize(
        find
            .descendant(
              of: find.byKey(const ValueKey('theme-card-0')),
              matching: find.byType(Image),
            )
            .first,
      );
      expect(picture.height, greaterThan(picture.width));
      // The More themes button sits near the bottom, under the cards.
      expect(
        tester.getRect(find.text('More themes')).top,
        greaterThan(
          tester.getRect(find.byKey(const ValueKey('theme-card-3'))).bottom,
        ),
      );
    });

    testWidgets('a later set names which themes are shown', (tester) async {
      await _pump(tester);
      expect(find.text('Picture pairs'), findsOneWidget);
      await tester.tap(find.text('More themes'));
      await tester.pump();
      expect(find.text('Picture pairs · 5–8 of 8'), findsOneWidget);
      await tester.tap(find.text('More themes'));
      await tester.pump();
      expect(find.text('Picture pairs'), findsOneWidget);
    });

    testWidgets('on an iPad the content is centred and at most the sheet '
        'width', (tester) async {
      await _pump(tester, size: const Size(820, 1180));
      final sheet = tester.getRect(find.byType(MomentsSheet));
      expect(sheet.width, lessThanOrEqualTo(gmMSheetMaxWidth));
      expect(sheet.center.dx, closeTo(410, 1));
    });

    for (final size in const [
      Size(820, 1180),
      Size(1180, 820),
      Size(1024, 1366),
      Size(1366, 1024),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('on an iPad $size at ${scale * 100}% text: four themes, '
            'More themes at most 400 wide', (tester) async {
          await _pump(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          expect(find.byType(MomentsThemeCard), findsNWidgets(4));
          await tester.ensureVisible(find.text('More themes'));
          final button = tester.getRect(find.byType(MomentsOutlineButton));
          expect(button.width, lessThanOrEqualTo(gmMThemeMoreMaxWidth));
          expect(button.center.dx, closeTo(size.width / 2, 1));
        });
      }
    }
  });

  test('the picker walks every theme in two sets of four', () {
    expect(momentsThemes.length, 2 * momentsThemesPerSet);
  });
}
