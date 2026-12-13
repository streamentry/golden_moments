import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_break_view.dart';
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
  int? round,
  bool foil = false,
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
          scene: const AssetImage('assets/images/moments/scene_roses.jpg'),
          round: round,
          foil: foil,
          onStartRoundAgain: round == null ? null : () => _calls.add('again'),
          onCarryOn: () => _calls.add('carry on'),
          onGoHome: () => _calls.add('home'),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  group('foil', () {
    testWidgets('a scene with sound and movement shows the foil', (
      tester,
    ) async {
      await _pump(tester, foil: true);
      expect(
        tester.widgetList<MomentsFoil>(find.byType(MomentsFoil)).single.show,
        isTrue,
      );
    });

    testWidgets('any other scene does not', (tester) async {
      await _pump(tester);
      expect(
        tester
            .widgetList<MomentsFoil>(find.byType(MomentsFoil))
            .every((f) => !f.show),
        isTrue,
      );
    });
  });

  setUpAll(_loadMomentsFonts);
  setUp(_calls.clear);

  testWidgets('shows the title and the actions, with no round outside Today', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Having a rest.'), findsOneWidget);
    // Outside Today: no round line and no restart.
    expect(find.textContaining('is waiting'), findsNothing);
    expect(find.text('Start this round again'), findsNothing);
    expect(find.text('Carry on'), findsOneWidget);
    expect(find.text('Go home'), findsOneWidget);
    // One filled action, and it is Carry on.
    expect(find.byType(MomentsPrimaryButton), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MomentsPrimaryButton),
        matching: find.text('Carry on'),
      ),
      findsOneWidget,
    );
    // Carry on comes first, above Go home.
    expect(
      tester.getTopLeft(find.text('Carry on')).dy,
      lessThan(tester.getTopLeft(find.text('Go home')).dy),
    );
  });

  testWidgets('in Today it names the waiting round and can restart it', (
    tester,
  ) async {
    await _pump(tester, round: 2);
    expect(find.text('Round 2 of 3 is waiting.'), findsOneWidget);
    await tester.tap(find.text('Start this round again'));
    expect(_calls, ['again']);
    // Still one filled action.
    expect(find.byType(MomentsPrimaryButton), findsOneWidget);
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
    await tester.tap(find.text('Go home'));
    expect(_calls, ['carry on', 'home']);
  });

  testWidgets('Vietnamese copy is used in Vietnamese', (tester) async {
    await _pump(tester, locale: const Locale('vi'));
    expect(find.text('Đang nghỉ một chút.'), findsOneWidget);
    expect(find.text('Chơi tiếp'), findsOneWidget);
    expect(find.text('Về trang chính'), findsOneWidget);
  });

  testWidgets('the title is a heading, the buttons are buttons and the '
      'scene is decorative', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(
      tester.getSemantics(find.text('Having a rest.')),
      matchesSemantics(isHeader: true, label: 'Having a rest.'),
    );
    for (final label in ['Carry on', 'Go home']) {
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
          w is MomentsSceneImage &&
          w.image == const AssetImage('assets/images/moments/scene_roses.jpg'),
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

    testWidgets('on a phone at 100% nothing needs scrolling', (tester) async {
      await _pump(tester);
      expect(find.text('Carry on').hitTestable(), findsOneWidget);
      expect(find.text('Go home').hitTestable(), findsOneWidget);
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
      final title = tester.getRect(find.text('Having a rest.'));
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
