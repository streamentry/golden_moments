import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/today_session_page.dart';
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

/// What the session asked each pairs round to be.
final _rounds = <({String key, List<String> ids, String? label})>[];

/// Stands in for the pairs board: a page with one button that finishes the
/// round, exactly as a completed board's "Carry on" does.
Widget _fakePairs(
  BuildContext context, {
  required String sessionKey,
  required List<ActivityPicture> pictures,
  required String? roundLabel,
  required VoidCallback onRoundFinished,
  required VoidCallback onBoardComplete,
}) {
  _rounds.add((
    key: sessionKey,
    ids: [for (final p in pictures) p.id],
    label: roundLabel,
  ));
  return Scaffold(
    body: Column(
      children: [
        Text('pairs $sessionKey ${roundLabel ?? "no label"}'),
        TextButton(onPressed: onBoardComplete, child: const Text('complete')),
        TextButton(onPressed: onRoundFinished, child: const Text('finish')),
      ],
    ),
  );
}

Future<void> _open(
  WidgetTester tester, {
  TodayStep initial = TodayStep.round1,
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
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => TodaySessionPage(
                    initial: initial,
                    pairsBuilder: _fakePairs,
                  ),
                ),
              ),
              child: const Text('home screen'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('home screen'));
  await tester.pumpAndSettle();
}

Future<TodayStep?> _saved() async =>
    (await const TodayProgressStore().load())?.step;

void main() {
  setUpAll(_loadMomentsFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _rounds.clear();
  });

  testWidgets('walks every step, saving at each tap and clearing at the end', (
    tester,
  ) async {
    await _open(tester);
    // Round 1: the garden things, in order, labelled.
    expect(find.text('pairs today-round-1 Round 1 of 3'), findsOneWidget);
    expect(_rounds.last.ids, [
      'rose',
      'watering-can',
      'tulip',
      'sunflower',
      'daisies',
      'butterfly',
    ]);
    // Nothing moves on by itself.
    await tester.pump(const Duration(minutes: 5));
    expect(find.text('pairs today-round-1 Round 1 of 3'), findsOneWidget);

    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    expect(find.text('The roses are together again.'), findsOneWidget);
    expect(find.text('Round 1 of 3'), findsOneWidget);
    expect(await _saved(), TodayStep.moment1);

    await tester.tap(find.text('Next round'));
    await tester.pumpAndSettle();
    expect(find.text('pairs today-round-2 Round 2 of 3'), findsOneWidget);
    expect(_rounds.last.ids, [
      'potted-plant',
      'wheelbarrow',
      'bucket',
      'broom',
      'birdhouse',
      'ladybird',
    ]);
    expect(await _saved(), TodayStep.round2);

    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    expect(find.text('All back in the shed.'), findsOneWidget);
    // Its own idea, not the one the round's board asked.
    expect(find.text('Ask: “What did you like to grow?”'), findsOneWidget);
    expect(find.textContaining('Who kept the tools'), findsNothing);
    expect(await _saved(), TodayStep.moment2);

    await tester.tap(find.text('Next round'));
    await tester.pumpAndSettle();
    expect(find.text('Round 3 of 3'), findsOneWidget);
    expect(
      find.text('Ask: “If you had a garden, what would you grow?”'),
      findsOneWidget,
    );
    expect(await _saved(), TodayStep.look3);

    await tester.tap(find.text('That’s all for today'));
    await tester.pumpAndSettle();
    expect(find.text('A lovely afternoon in the garden.'), findsOneWidget);
    expect(await _saved(), isNull);
  });

  testWidgets('finishing clears the round boards too', (tester) async {
    const sessions = GentleSessionStore();
    await _open(tester, initial: TodayStep.look3);
    await tester.tap(find.text('That’s all for today'));
    await tester.pumpAndSettle();
    expect(await sessions.load('today-round-1'), isNull);
    expect(await sessions.load('today-round-2'), isNull);
    expect(await _saved(), isNull);
  });

  testWidgets('resuming from a saved step opens that step', (tester) async {
    await _open(tester, initial: TodayStep.moment2);
    expect(find.text('All back in the shed.'), findsOneWidget);
    expect(find.text('Round 2 of 3'), findsOneWidget);
    expect(_rounds, isEmpty);
  });

  testWidgets('a pairs round resumes under its own key', (tester) async {
    await _open(tester, initial: TodayStep.round2);
    expect(_rounds.single.key, 'today-round-2');
    expect(_rounds.single.label, 'Round 2 of 3');
  });

  testWidgets('One more round plays garden pairs and returns to the end', (
    tester,
  ) async {
    await _open(tester, initial: TodayStep.look3);
    await tester.tap(find.text('That’s all for today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('One more round'));
    await tester.pumpAndSettle();
    expect(find.text('pairs today-extra no label'), findsOneWidget);
    expect(_rounds.last.ids.take(2), ['rose', 'watering-can']);
    expect(_rounds.last.label, isNull);

    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    expect(find.text('A lovely afternoon in the garden.'), findsOneWidget);
    // Still no saved session: the extra round is not part of Today.
    expect(await _saved(), isNull);
  });

  testWidgets('Back to home at the end returns to the first route', (
    tester,
  ) async {
    await _open(tester, initial: TodayStep.look3);
    await tester.tap(find.text('That’s all for today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.text('home screen'), findsOneWidget);
  });

  group('Take a break', () {
    testWidgets('Carry on returns to the same step', (tester) async {
      await _open(tester, initial: TodayStep.moment1);
      await tester.tap(find.bySemanticsLabel('Take a break'));
      await tester.pumpAndSettle();
      expect(find.text('Having a rest.'), findsOneWidget);
      expect(find.text('Round 1 of 3 is waiting.'), findsOneWidget);
      await tester.tap(find.text('Carry on'));
      await tester.pumpAndSettle();
      expect(find.text('The roses are together again.'), findsOneWidget);
      expect(await _saved(), TodayStep.moment1);
    });

    testWidgets('Go to home leaves with the step saved', (tester) async {
      await _open(tester, initial: TodayStep.look3);
      await tester.tap(find.bySemanticsLabel('Take a break'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Go home'));
      await tester.pumpAndSettle();
      expect(find.text('home screen'), findsOneWidget);
      expect(await _saved(), TodayStep.look3);
    });
  });

  testWidgets('reset forgets the session and the round boards', (tester) async {
    const sessions = GentleSessionStore();
    const store = TodayProgressStore();
    await store.save(const TodayProgress(TodayStep.round2));
    await sessions.save(
      'today-round-2',
      const GentleSession(cards: ['a', 'a'], matched: [], selected: [0]),
    );
    await TodaySessionPage.reset();
    expect(await store.load(), isNull);
    expect(await sessions.load('today-round-2'), isNull);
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
          await _open(
            tester,
            initial: TodayStep.moment2,
            size: size,
            textScale: scale,
            locale: const Locale('vi'),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('progress is kept for Continue', () {
    testWidgets('opening round 1 saves it, so an early break can continue', (
      tester,
    ) async {
      await _open(tester);
      expect(await _saved(), TodayStep.round1);
    });

    testWidgets('opening round 2 saves it', (tester) async {
      await _open(tester, initial: TodayStep.round2);
      expect(await _saved(), TodayStep.round2);
    });

    testWidgets('a finished board moves the saved step on before Carry on', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.text('complete'));
      await tester.pumpAndSettle();
      // Still on the board, but a break here must not replay the round.
      expect(find.text('pairs today-round-1 Round 1 of 3'), findsOneWidget);
      expect(await _saved(), TodayStep.moment1);
    });

    testWidgets('a finished round 2 board saves the second moment', (
      tester,
    ) async {
      await _open(tester, initial: TodayStep.round2);
      await tester.tap(find.text('complete'));
      await tester.pumpAndSettle();
      expect(await _saved(), TodayStep.moment2);
    });

    testWidgets('the step is not saved again at the end', (tester) async {
      await _open(tester, initial: TodayStep.look3);
      await tester.tap(find.text('That’s all for today'));
      await tester.pumpAndSettle();
      expect(await _saved(), isNull);
    });
  });
}
