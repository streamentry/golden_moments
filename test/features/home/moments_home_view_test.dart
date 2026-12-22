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
            now: now ?? DateTime(2026, 12, 12, 15),
            onStart: () => _calls.add('start'),
            onPicturePairs: () => _calls.add('pairs'),
            onLookTogether: () => _calls.add('look'),
            onForCarers: () => _calls.add('carers'),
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

  testWidgets('shows one Start, the two activities and the carer chip', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Picture pairs'), findsOneWidget);
    expect(find.text('Look together'), findsOneWidget);
    expect(find.text('For carers'), findsOneWidget);
    expect(find.byType(MomentsPrimaryButton), findsOneWidget);
  });

  testWidgets('each control calls its own action', (tester) async {
    await _pump(tester);
    for (final label in [
      'Start',
      'Picture pairs',
      'Look together',
      'For carers',
    ]) {
      await tester.tap(find.text(label));
    }
    expect(_calls, ['start', 'pairs', 'look', 'carers']);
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

    testWidgets('the sheet stays at most 640 wide on iPad', (tester) async {
      await _pump(tester, size: const Size(1180, 820));
      expect(
        tester.getSize(find.byType(MomentsSheet)).width,
        lessThanOrEqualTo(gmMSheetMaxWidth),
      );
    });

    testWidgets('on a phone at 100% nothing needs scrolling', (tester) async {
      await _pump(tester);
      expect(find.text('Look together').hitTestable(), findsOneWidget);
      expect(find.text('For carers').hitTestable(), findsOneWidget);
    });
  });
}
