import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The shipped Moments families, so layout is measured with real glyphs.
Future<void> _loadMomentsFonts() async {
  final atkinson = FontLoader(gmMFontFamily)
    ..addFont(
      rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
    );
  final charis = FontLoader(gmMDisplayFontFamily)
    ..addFont(rootBundle.load('assets/fonts/Charis-Bold.ttf'));
  await Future.wait([atkinson.load(), charis.load()]);
}

ActivityPicture _picture(String id) =>
    ActivityPicture.samples.firstWhere((p) => p.id == id);

final List<ActivityPicture> _round1 = [
  for (final id in const ['rose', 'watering-can', 'tulip', 'sunflower'])
    _picture(id),
];

Widget _app({
  String? roundLabel,
  VoidCallback? onRoundFinished,
  bool keepPictureOrder = false,
  String sessionKey = 'today-round-1',
  List<ActivityPicture>? pictures,
}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: gmRedesign
      ? gmBuildMomentsTheme(highContrast: false, area: GmMomentsArea.player)
      : gmBuildTheme(),
  home: GentleGamePage(
    pictures: pictures ?? _round1,
    sessionKey: sessionKey,
    roundLabel: roundLabel,
    onRoundFinished: onRoundFinished,
    keepPictureOrder: keepPictureOrder,
  ),
);

Finder _tilesNamed(String name) =>
    find.bySemanticsLabel(RegExp('^$name, tile \\d+\$'));

Future<void> _findPair(WidgetTester tester, String name) async {
  final tiles = _tilesNamed(name);
  expect(tiles, findsNWidgets(2), reason: name);
  await tester.tap(tiles.at(0));
  await tester.pump();
  await tester.tap(tiles.at(1));
  await tester.pump();
}

void main() {
  setUpAll(_loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('keepPictureOrder takes the first two pictures, not a draw', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    // Whatever the random draw, the board is always rose and watering can.
    for (var i = 0; i < 5; i++) {
      await tester.pumpWidget(_app(keepPictureOrder: true));
      await tester.pumpAndSettle();
      expect(_tilesNamed('Rose'), findsNWidgets(2));
      expect(_tilesNamed('Watering can'), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox());
    }
    handle.dispose();
  });

  testWidgets('without the new options the board is unchanged', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Round 1 of 3'), findsNothing);
    expect(find.text('Carry on'), findsNothing);
  });

  // The Moments view is chosen when the app is built with
  // --dart-define=GM_REDESIGN=true, so these run in that build.
  group('Today round (Moments)', () {
    testWidgets('shows the chip; Carry on only when complete, then calls', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      var finished = 0;
      await tester.pumpWidget(
        _app(
          roundLabel: 'Round 1 of 3',
          onRoundFinished: () => finished++,
          keepPictureOrder: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Round 1 of 3'), findsOneWidget);
      expect(find.text('Carry on'), findsNothing);

      await _findPair(tester, 'Rose');
      expect(find.text('Carry on'), findsNothing);
      await _findPair(tester, 'Watering can');
      await tester.pumpAndSettle();
      expect(find.text('Carry on'), findsOneWidget);
      expect(find.text('Play again'), findsNothing);
      expect(find.text('Done for now'), findsNothing);
      // Never advances by itself.
      expect(finished, 0);

      await tester.tap(find.text('Carry on'));
      await tester.pumpAndSettle();
      expect(finished, 1);
      handle.dispose();
    }, skip: !gmRedesign);

    testWidgets('Carry on clears the round saved board', (tester) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      const store = GentleSessionStore();
      await tester.pumpWidget(
        _app(
          roundLabel: 'Round 1 of 3',
          onRoundFinished: () {},
          keepPictureOrder: true,
        ),
      );
      await tester.pumpAndSettle();
      await _findPair(tester, 'Rose');
      await tester.pumpAndSettle();
      // A half-done board is kept per round.
      expect(await store.load('today-round-1'), isNotNull);
      expect(await store.load('today-round-2'), isNull);
      await _findPair(tester, 'Watering can');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carry on'));
      await tester.pumpAndSettle();
      expect(await store.load('today-round-1'), isNull);
      handle.dispose();
    }, skip: !gmRedesign);
  });
}
