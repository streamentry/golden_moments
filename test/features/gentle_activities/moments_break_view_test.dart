import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_break_view.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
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

Future<void> _pump(
  WidgetTester tester, {
  bool saved = true,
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
        home: MomentsBreakView(
          saved: saved,
          onCarryOn: () => _calls.add('carry on'),
          onGoHome: () => _calls.add('home'),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(_loadMomentsFonts);
  setUp(_calls.clear);

  testWidgets('shows the title, the saved line and both actions', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Let’s rest a while.'), findsOneWidget);
    expect(find.text('Your place is saved.'), findsOneWidget);
    expect(find.text('Carry on'), findsOneWidget);
    expect(find.text('Go to home'), findsOneWidget);
    // One filled action, and it is Carry on.
    expect(find.byType(MomentsPrimaryButton), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MomentsPrimaryButton),
        matching: find.text('Carry on'),
      ),
      findsOneWidget,
    );
    // Carry on comes first, above Go to home.
    expect(
      tester.getTopLeft(find.text('Carry on')).dy,
      lessThan(tester.getTopLeft(find.text('Go to home')).dy),
    );
  });

  testWidgets('never claims a save that did not happen', (tester) async {
    await _pump(tester, saved: false);
    expect(find.text('Let’s rest a while.'), findsOneWidget);
    expect(find.text('Your place is saved.'), findsNothing);
    expect(find.text('Carry on'), findsOneWidget);
    expect(find.text('Go to home'), findsOneWidget);
  });

  testWidgets('has no timer, warning or quit wording', (tester) async {
    await _pump(tester);
    for (final word in ['Quit', 'lost', 'seconds', 'Score']) {
      expect(find.textContaining(word), findsNothing, reason: word);
    }
  });

  testWidgets('each button calls its own action', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Carry on'));
    await tester.tap(find.text('Go to home'));
    expect(_calls, ['carry on', 'home']);
  });

  testWidgets('Vietnamese copy is used in Vietnamese', (tester) async {
    await _pump(tester, locale: const Locale('vi'));
    expect(find.text('Mình nghỉ một chút nhé.'), findsOneWidget);
    expect(find.text('Chỗ đang chơi đã được lưu.'), findsOneWidget);
    expect(find.text('Chơi tiếp'), findsOneWidget);
    expect(find.text('Về trang chính'), findsOneWidget);
  });

  testWidgets('the title is a heading, the buttons are buttons and the '
      'scene is decorative', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(
      tester.getSemantics(find.text('Let’s rest a while.')),
      matchesSemantics(isHeader: true, label: 'Let’s rest a while.'),
    );
    for (final label in ['Carry on', 'Go to home']) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(label))
            .flagsCollection
            .isButton,
        isTrue,
        reason: label,
      );
    }
    final scene = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).image?.image == momentsHomeScene,
    );
    expect(scene, findsOneWidget);
    expect(
      find.ancestor(of: scene, matching: find.byType(ExcludeSemantics)),
      findsWidgets,
    );
    handle.dispose();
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
          await tester.scrollUntilVisible(
            find.text('Go to home'),
            100,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Go to home').hitTestable(), findsOneWidget);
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

    testWidgets('on a phone at 100% nothing needs scrolling', (tester) async {
      await _pump(tester);
      expect(find.text('Carry on').hitTestable(), findsOneWidget);
      expect(find.text('Go to home').hitTestable(), findsOneWidget);
    });
  });

  group('on an iPad', () {
    testWidgets('upright: buttons are 560 wide and centred', (tester) async {
      await _pump(tester, size: const Size(820, 1180));
      final sheet = tester.getRect(find.byType(MomentsSheet));
      expect(sheet.width, gmMTabletSheetWidth);
      expect(sheet.center.dx, closeTo(410, 1));
      expect(sheet.bottom, greaterThan(1180 - 40));
      final carryOn = tester.getRect(find.byType(MomentsPrimaryButton));
      expect(carryOn.width, gmMTabletSheetWidth - 2 * gmMSheetInset);
    });

    testWidgets('on its side: the buttons are in the right half', (
      tester,
    ) async {
      await _pump(tester, size: const Size(1180, 820));
      final carryOn = tester.getRect(find.byType(MomentsPrimaryButton));
      expect(carryOn.left, greaterThanOrEqualTo(590));
      expect(carryOn.width, lessThanOrEqualTo(gmMTabletSideColumn));
      final title = tester.getRect(find.text('Let’s rest a while.'));
      expect(title.bottom, lessThan(carryOn.top));
    });

    for (final size in const [
      Size(1024, 1366),
      Size(1366, 1024),
      Size(507, 1180),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('$size at ${scale * 100}% text', (tester) async {
          await _pump(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
