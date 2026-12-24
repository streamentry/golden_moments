import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_today_views.dart';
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

const _sizes = [
  Size(320, 568),
  Size(375, 667),
  Size(390, 844),
  Size(820, 1180),
  Size(1180, 820),
];

Future<void> _pumpHome(
  WidgetTester tester,
  Widget Function(BuildContext) view, {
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
        home: Builder(builder: view),
      ),
    ),
  );
  await tester.pump();
}

Widget _moment(BuildContext context) => MomentsPictureMomentView(
  scene: momentsRosesScene,
  roundLabel: context.l10n.momentsRoundOf(1, 3),
  title: context.l10n.momentsRosesTogether,
  idea: context.l10n.momentsIdeaRoses,
  primaryLabel: context.l10n.momentsNextRound,
  primaryIcon: GmMIcon.arrowRight,
  onPrimary: () => _calls.add('primary'),
  onTakeBreak: () => _calls.add('break'),
);

Widget _look(BuildContext context) => MomentsPictureMomentView(
  scene: momentsVegScene,
  roundLabel: context.l10n.momentsRoundOf(3, 3),
  idea: context.l10n.momentsIdeaGrow,
  primaryLabel: context.l10n.momentsAllForToday,
  primaryIcon: GmMIcon.check,
  onPrimary: () => _calls.add('primary'),
  onTakeBreak: () => _calls.add('break'),
);

Widget _end(BuildContext context) => MomentsSessionEndView(
  onBackToHome: () => _calls.add('home'),
  onOneMoreRound: () => _calls.add('more'),
);

void main() {
  setUpAll(_loadMomentsFonts);
  setUp(_calls.clear);

  group('picture moment', () {
    testWidgets('shows the round, title, idea and one primary button', (
      tester,
    ) async {
      await _pumpHome(tester, _moment);
      expect(find.text('Round 1 of 3'), findsOneWidget);
      expect(find.text('The roses are together again.'), findsOneWidget);
      expect(find.text('Conversation idea'), findsOneWidget);
      expect(
        find.text('Ask: “Where does the smell of roses take you?”'),
        findsOneWidget,
      );
      expect(find.text('Hide'), findsOneWidget);
      expect(find.text('Next round'), findsOneWidget);
      expect(find.byType(MomentsPrimaryButton), findsOneWidget);
      // No music button, no score, no count.
      expect(find.byType(MomentsRoundIconButton), findsNothing);
    });

    testWidgets('Hide folds the idea and Show opens it again', (tester) async {
      await _pumpHome(tester, _moment);
      await tester.tap(find.text('Hide'));
      await tester.pump();
      expect(find.textContaining('smell of roses'), findsNothing);
      expect(find.text('Show'), findsOneWidget);
      await tester.tap(find.text('Show'));
      await tester.pump();
      expect(find.textContaining('smell of roses'), findsOneWidget);
    });

    testWidgets('the primary button and the break button call back', (
      tester,
    ) async {
      await _pumpHome(tester, _moment);
      await tester.tap(find.text('Next round'));
      await tester.tap(find.text('Take a break'));
      expect(_calls, ['primary', 'break']);
    });

    testWidgets('the corner break button is a button named Take a break', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpHome(tester, _moment);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Take a break')),
        matchesSemantics(
          label: 'Take a break',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      final size = tester.getSize(find.byType(MomentsSecondaryButton));
      expect(size.shortestSide, greaterThanOrEqualTo(gmTargetPrimary));
      handle.dispose();
    });

    testWidgets('the look-together round has no title and its own button', (
      tester,
    ) async {
      await _pumpHome(tester, _look);
      expect(find.text('Round 3 of 3'), findsOneWidget);
      expect(
        find.text('Ask: “If you had a garden, what would you grow?”'),
        findsOneWidget,
      );
      expect(find.text('That’s all for today'), findsOneWidget);
      await tester.tap(find.text('That’s all for today'));
      expect(_calls, ['primary']);
    });

    testWidgets('Vietnamese copy is used in Vietnamese', (tester) async {
      await _pumpHome(tester, _moment, locale: const Locale('vi'));
      expect(find.text('Vòng 1 trên 3'), findsOneWidget);
      expect(find.text('Những bông hồng lại về bên nhau.'), findsOneWidget);
      expect(find.text('Vòng tiếp theo'), findsOneWidget);
      expect(find.bySemanticsLabel('Nghỉ một chút'), findsWidgets);
    });

    for (final size in _sizes) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('fits $size at ${scale * 100}% text', (tester) async {
          await _pumpHome(tester, _moment, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          await tester.scrollUntilVisible(
            find.text('Next round'),
            100,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Next round').hitTestable(), findsOneWidget);
          await _pumpHome(
            tester,
            _look,
            size: size,
            textScale: scale,
            locale: const Locale('vi'),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('on an iPad', () {
    testWidgets('the photo moment: 560 sheet upright, split on its side', (
      tester,
    ) async {
      await _pumpHome(tester, _moment, size: const Size(820, 1180));
      var button = tester.getRect(find.byType(MomentsPrimaryButton));
      final sheet = tester.getRect(find.byType(MomentsSheet));
      expect(sheet.width, gmMTabletSheetWidth);
      expect(sheet.center.dx, closeTo(410, 1));
      expect(button.center.dx, closeTo(410, 1));
      // Take a break stays on the picture, at its top start.
      var corner = tester.getRect(find.byType(MomentsSecondaryButton));
      expect(corner.left, lessThan(40));
      expect(corner.top, lessThan(80));
      expect(corner.bottom, lessThan(button.top));

      await _pumpHome(tester, _moment, size: const Size(1180, 820));
      button = tester.getRect(find.byType(MomentsPrimaryButton));
      expect(button.left, greaterThanOrEqualTo(590));
      expect(button.width, lessThanOrEqualTo(gmMTabletSideColumn));
      corner = tester.getRect(find.byType(MomentsSecondaryButton));
      expect(corner.right, lessThanOrEqualTo(590));
      expect(corner.left, lessThan(40));
      expect(corner.top, lessThan(80));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the session end: three cards fit the iPad column', (
      tester,
    ) async {
      await _pumpHome(tester, _end, size: const Size(1180, 820));
      expect(find.text('Roses'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final size in const [
      Size(1024, 1366),
      Size(1366, 1024),
      Size(507, 1180),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('every screen at $size and ${scale * 100}% text', (
          tester,
        ) async {
          for (final view in [_moment, _look, _end]) {
            await _pumpHome(tester, view, size: size, textScale: scale);
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  });

  group('session end', () {
    testWidgets('shows the sentence, three pictures and two actions', (
      tester,
    ) async {
      await _pumpHome(tester, _end);
      expect(find.text('A lovely afternoon in the garden.'), findsOneWidget);
      expect(find.text('Roses'), findsOneWidget);
      expect(find.text('Shed'), findsOneWidget);
      expect(find.text('Vegetables'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('One more round'), findsOneWidget);
      expect(find.byType(MomentsPrimaryButton), findsOneWidget);
      // The three pictures are not buttons.
      expect(find.byType(MomentsThemeCard), findsNothing);
    });

    testWidgets('the two buttons call back', (tester) async {
      await _pumpHome(tester, _end);
      await tester.tap(find.text('Home'));
      await tester.tap(find.text('One more round'));
      expect(_calls, ['home', 'more']);
    });

    testWidgets('the pictures are named but not buttons', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpHome(tester, _end);
      for (final name in ['Roses', 'Shed', 'Vegetables']) {
        expect(
          tester.getSemantics(find.text(name)),
          matchesSemantics(label: name, isImage: true),
        );
      }
      handle.dispose();
    });

    testWidgets('the sentence is the same at every time of day', (
      tester,
    ) async {
      // The view takes no clock at all.
      await _pumpHome(tester, _end);
      expect(find.textContaining('afternoon'), findsOneWidget);
      expect(find.textContaining('morning'), findsNothing);
      expect(find.textContaining('evening'), findsNothing);
    });

    testWidgets('Vietnamese copy is used in Vietnamese', (tester) async {
      await _pumpHome(tester, _end, locale: const Locale('vi'));
      expect(find.text('Một buổi chiều thật đẹp trong vườn.'), findsOneWidget);
      expect(find.text('Hoa hồng'), findsOneWidget);
      expect(find.text('Nhà kho'), findsOneWidget);
      expect(find.text('Rau củ'), findsOneWidget);
      expect(find.text('Trang chính'), findsOneWidget);
      expect(find.text('Thêm một vòng'), findsOneWidget);
    });

    for (final size in _sizes) {
      for (final scale in [1.0, 2.0]) {
        for (final locale in const [Locale('en'), Locale('vi')]) {
          testWidgets('fits $size at ${scale * 100}% text in $locale', (
            tester,
          ) async {
            await _pumpHome(
              tester,
              _end,
              size: size,
              textScale: scale,
              locale: locale,
            );
            expect(tester.takeException(), isNull);
            await tester.scrollUntilVisible(
              find.byType(MomentsButtonRow),
              100,
              scrollable: find.byType(Scrollable).first,
            );
            expect(
              find.byType(MomentsButtonRow).hitTestable(),
              findsOneWidget,
            );
            // A name never breaks inside a word: every name is one line,
            // as tall as the shortest one ("Shed").
            final names = locale.languageCode == 'en'
                ? ['Roses', 'Shed', 'Vegetables']
                : ['Hoa hồng', 'Nhà kho', 'Rau củ'];
            final heights = [
              for (final name in names) tester.getSize(find.text(name)).height,
            ];
            expect(heights.toSet(), hasLength(1), reason: '$heights');
            // Every picture card stays at least 64 tall.
            for (final name in ['Roses', 'Shed', 'Vegetables']) {
              if (locale.languageCode != 'en') continue;
              final card = find.ancestor(
                of: find.text(name),
                matching: find.byType(DecoratedBox),
              );
              expect(
                tester.getSize(card.first).height,
                greaterThanOrEqualTo(gmTargetHero),
              );
            }
          });
        }
      }
    }
  });
}
