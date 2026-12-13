import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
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
  required String roundLabel,
  required VoidCallback onRoundFinished,
}) {
  _rounds.add((
    key: sessionKey,
    ids: [for (final p in pictures) p.id],
    label: roundLabel,
  ));
  return Scaffold(
    body: Column(
      children: [
        Text('pairs $sessionKey $roundLabel'),
        TextButton(onPressed: onRoundFinished, child: const Text('finish')),
      ],
    ),
  );
}

/// Lets a scene picture decode (real time), then lets its fade finish.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: gmMDurationTransition));
  }
  await tester.pumpAndSettle();
}

const _cottage = 'garden-cottage';

Future<void> _open(
  WidgetTester tester, {
  TodayProgress? resume,
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
  Random? random,
  List<MomentsScene> scenes = momentsScenes,
  MomentsScene? scene,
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
                    resume: resume,
                    scene: scene,
                    random: random,
                    scenes: scenes,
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
  await _settle(tester);
}

Future<TodayProgress?> _saved() => const TodayProgressStore().load();

TodayProgress _at(TodayStep step, {int seed = 1}) =>
    TodayProgress(step, sceneId: _cottage, seed: seed);

void main() {
  setUpAll(_loadMomentsFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _rounds.clear();
  });

  Future<void> threePairs() =>
      const GentlePreferencesStore().save(const GentlePreferences(pairs: 3));

  group('Start picks a scene', () {
    testWidgets('from the themes the person enjoys', (tester) async {
      await const MomentsFirstRunStore().saveInterests(['music']);
      await _open(tester, random: Random(3));
      final id = (await _saved())!.sceneId!;
      expect(id, startsWith('music-'));
      expect(_rounds.single.key, startsWith('scene-$id-1'));
    });

    testWidgets('from all scenes when nothing is saved', (tester) async {
      await _open(tester, random: Random(5));
      final saved = (await _saved())!;
      expect(momentsScenes.map((s) => s.id), contains(saved.sceneId));
      expect(saved.step, TodayStep.round1);
    });

    testWidgets('or plays the one Home already shows', (tester) async {
      await const MomentsFirstRunStore().saveInterests(['music']);
      final cottage = momentsScenes.firstWhere((s) => s.id == _cottage);
      await _open(tester, random: Random(3), scene: cottage);
      expect((await _saved())!.sceneId, _cottage);
      expect(await const TodayProgressStore().loadLastScene(), _cottage);
    });

    testWidgets('and remembers it, so the next Start can pick another', (
      tester,
    ) async {
      await _open(tester, random: Random(5));
      final first = (await _saved())!.sceneId;
      expect(await const TodayProgressStore().loadLastScene(), first);
    });
  });

  testWidgets('walks every step, saving at each tap and clearing at the end', (
    tester,
  ) async {
    await threePairs();
    await _open(tester, resume: _at(TodayStep.round1));
    expect(
      find.text('pairs scene-garden-cottage-1 Round 1 of 3'),
      findsOneWidget,
    );
    expect(_rounds.last.ids, ['rose', 'wheelbarrow', 'butterfly']);
    expect(await _saved(), _at(TodayStep.round1));
    // Nothing moves on by itself.
    await tester.pump(const Duration(minutes: 5));
    expect(
      find.text('pairs scene-garden-cottage-1 Round 1 of 3'),
      findsOneWidget,
    );

    await tester.tap(find.text('finish'));
    await _settle(tester);
    expect(
      find.text('Rose, wheelbarrow and butterfly are together again.'),
      findsOneWidget,
    );
    expect(await _saved(), _at(TodayStep.moment1));

    await tester.tap(find.text('Next round'));
    await _settle(tester);
    expect(_rounds.last.ids, ['birdhouse', 'garden-bench', 'foxgloves']);
    expect(await _saved(), _at(TodayStep.round2));

    await tester.tap(find.text('finish'));
    await _settle(tester);
    expect(
      find.text('Birdhouse, garden bench and foxgloves are together again.'),
      findsOneWidget,
    );
    expect(await _saved(), _at(TodayStep.moment2));

    await tester.tap(find.text('Next round'));
    await _settle(tester);
    expect(find.text('Round 3 of 3'), findsOneWidget);
    expect(await _saved(), _at(TodayStep.look3));

    await tester.tap(find.text('That’s all for today'));
    await _settle(tester);
    expect(find.text('A lovely afternoon in the garden.'), findsOneWidget);
    expect(await _saved(), isNull);
  });

  testWidgets('finishing clears the round boards too', (tester) async {
    const sessions = GentleSessionStore();
    const board = GentleSession(cards: ['a', 'a'], matched: [], selected: [0]);
    await sessions.save('scene-$_cottage-1', board);
    await sessions.save('scene-$_cottage-2', board);
    await _open(tester, resume: _at(TodayStep.look3));
    await tester.tap(find.text('That’s all for today'));
    await _settle(tester);
    expect(await sessions.load('scene-$_cottage-1'), isNull);
    expect(await sessions.load('scene-$_cottage-2'), isNull);
    expect(await _saved(), isNull);
  });

  group('Continue', () {
    testWidgets('reopens the same scene at the saved step', (tester) async {
      await threePairs();
      await _open(tester, resume: _at(TodayStep.moment2));
      expect(find.text('Round 2 of 3'), findsOneWidget);
      expect(
        find.text('Birdhouse, garden bench and foxgloves are together again.'),
        findsOneWidget,
      );
      expect(_rounds, isEmpty);
    });

    testWidgets('a pairs round resumes under its own key', (tester) async {
      await _open(tester, resume: _at(TodayStep.round2));
      expect(_rounds.single.key, 'scene-$_cottage-2');
      expect(_rounds.single.label, 'Round 2 of 3');
      expect(await _saved(), _at(TodayStep.round2));
    });

    testWidgets('a saved value without a scene starts a fresh scene', (
      tester,
    ) async {
      // What the app saved before scenes were picked.
      SharedPreferences.setMockInitialValues({
        TodayProgressStore.storageKey: '{"v":1,"step":"moment2"}',
      });
      final old = await const TodayProgressStore().load();
      expect(old, isNotNull);
      expect(old!.sceneId, isNull);
      await _open(tester, resume: old, random: Random(2));
      final saved = (await _saved())!;
      expect(saved.step, TodayStep.round1);
      expect(saved.sceneId, isNotNull);
      expect(_rounds.single.label, 'Round 1 of 3');
    });

    testWidgets('a scene that is no longer in the app starts a fresh one', (
      tester,
    ) async {
      await _open(
        tester,
        resume: const TodayProgress(TodayStep.look3, sceneId: 'gone', seed: 1),
        random: Random(2),
      );
      expect((await _saved())!.step, TodayStep.round1);
    });
  });

  group('a board of two', () {
    testWidgets('takes two of the three, the same two after Continue', (
      tester,
    ) async {
      // Level 1: 2 pairs.
      await _open(tester, resume: _at(TodayStep.round1, seed: 11));
      final first = _rounds.last.ids;
      expect(first, hasLength(2));
      expect(['rose', 'wheelbarrow', 'butterfly'], containsAll(first));

      // Carried on with the same saved seed: the same two.
      _rounds.clear();
      await tester.pumpWidget(const SizedBox());
      await _open(tester, resume: await _saved());
      expect(_rounds.last.ids, first);
    });

    testWidgets('the sentence and the end name exactly those two', (
      tester,
    ) async {
      await _open(tester, resume: _at(TodayStep.round1, seed: 11));
      final names = {
        'rose': 'Rose',
        'wheelbarrow': 'Wheelbarrow',
        'butterfly': 'Butterfly',
      };
      final ids = _rounds.last.ids;
      final sentence = '${names[ids[0]]} and ${names[ids[1]]!.toLowerCase()}';
      await tester.tap(find.text('finish'));
      await _settle(tester);
      expect(find.text('$sentence are together again.'), findsOneWidget);
    });

    test('the pick is stable and varies with the seed', () {
      final scene = momentsScenes.firstWhere((s) => s.id == _cottage);
      List<String> pick(int seed) => [
        for (final p in momentsRoundThings(scene, 1, 2, seed)) p.id,
      ];
      final seen = <String>{};
      for (var seed = 0; seed < 40; seed++) {
        expect(pick(seed), pick(seed));
        expect(pick(seed), hasLength(2));
        seen.add(pick(seed).join(','));
      }
      // The three things in order; two of them, in that order.
      expect(seen.length, greaterThan(1));
      expect(momentsRoundThings(scene, 1, 3, 4), hasLength(3));
    });
  });

  testWidgets('One more round plays another scene', (tester) async {
    await _open(tester, resume: _at(TodayStep.look3));
    await tester.tap(find.text('That’s all for today'));
    await _settle(tester);
    await tester.tap(find.text('One more round'));
    await _settle(tester);
    final saved = (await _saved())!;
    expect(saved.step, TodayStep.round1);
    expect(saved.sceneId, isNot(_cottage));
    expect(_rounds.last.label, 'Round 1 of 3');
  });

  testWidgets('Back to home at the end returns to the first route', (
    tester,
  ) async {
    await _open(tester, resume: _at(TodayStep.look3));
    await tester.tap(find.text('That’s all for today'));
    await _settle(tester);
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.text('home screen'), findsOneWidget);
  });

  group('Take a break', () {
    testWidgets('Carry on returns to the same step', (tester) async {
      await threePairs();
      await _open(tester, resume: _at(TodayStep.moment1));
      await tester.tap(find.bySemanticsLabel('Take a break'));
      await _settle(tester);
      expect(find.text('Having a rest.'), findsOneWidget);
      // Round 1's board is finished; round 2 is the one waiting.
      expect(find.text('Round 1 of 3 is waiting.'), findsNothing);
      expect(find.text('Round 2 of 3 is waiting.'), findsOneWidget);
      await tester.tap(find.text('Carry on'));
      await _settle(tester);
      expect(
        find.text('Rose, wheelbarrow and butterfly are together again.'),
        findsOneWidget,
      );
      expect(await _saved(), _at(TodayStep.moment1));
    });

    testWidgets('Go to home leaves with the step saved', (tester) async {
      await _open(tester, resume: _at(TodayStep.look3));
      await tester.tap(find.bySemanticsLabel('Take a break'));
      await _settle(tester);
      // On the whole scene no round is left to wait.
      expect(find.textContaining('is waiting'), findsNothing);
      await tester.tap(find.text('Go home'));
      await tester.pumpAndSettle();
      expect(find.text('home screen'), findsOneWidget);
      expect(await _saved(), _at(TodayStep.look3));
    });
  });

  testWidgets('reset forgets the session and the round boards', (tester) async {
    const sessions = GentleSessionStore();
    const store = TodayProgressStore();
    await store.save(_at(TodayStep.round2));
    await sessions.save(
      'scene-$_cottage-2',
      const GentleSession(cards: ['a', 'a'], matched: [], selected: [0]),
    );
    await TodaySessionPage.reset();
    expect(await store.load(), isNull);
    expect(await sessions.load('scene-$_cottage-2'), isNull);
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
            resume: _at(TodayStep.moment2),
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
      await _open(tester, resume: _at(TodayStep.round1));
      expect(await _saved(), _at(TodayStep.round1));
    });

    testWidgets('the step is not saved again at the end', (tester) async {
      await _open(tester, resume: _at(TodayStep.look3));
      await tester.tap(find.text('That’s all for today'));
      await _settle(tester);
      expect(await _saved(), isNull);
    });
  });
}
