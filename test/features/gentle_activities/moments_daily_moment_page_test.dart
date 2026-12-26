import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_daily.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_daily_moment_page.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

final DateTime _day = DateTime(2026, 12, 22, 9);

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    VoidCallback? onDone,
    Size size = const Size(390, 844),
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) async {
    await pumpCarer(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  MomentsDailyMomentPage(onDone: onDone, clock: () => _day),
            ),
          ),
          child: const Text('opener'),
        ),
      ),
      size: size,
      textScale: textScale,
      locale: locale,
    );
    await tester.tap(find.text('opener'));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String label) async {
    // Previous has only an arrow; its name is spoken.
    final button = label == 'Previous'
        ? find.byWidgetPredicate(
            (w) => w is MomentsRoundIconButton && w.label == label,
          )
        : find.text(label);
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await settle(tester);
  }

  final l10n = lookupAppLocalizations(const Locale('en'));
  final names = [
    for (final scene in momentsDailyScenes(_day, momentsScenes))
      scene.name(l10n),
  ];
  Future<MomentHistory> history() => const MomentHistoryStore().load();

  testWidgets("shows the day's three pictures, then the end", (tester) async {
    await open(tester);
    expect(find.text('Today’s pictures · 1 of 3'), findsOneWidget);
    expect(find.text(names[0]), findsOneWidget);
    // Each idea is of its picture's own theme.
    final scenes = momentsDailyScenes(_day, momentsScenes);
    expect(find.text(momentsDailyIdeas(scenes).first(l10n)), findsOneWidget);
    // Previous is there but does nothing on the first picture.
    await tap(tester, 'Previous');
    expect(find.text('Today’s pictures · 1 of 3'), findsOneWidget);
    await tap(tester, 'Next');
    expect(find.text(names[1]), findsOneWidget);
    await tap(tester, 'Previous');
    expect(find.text(names[0]), findsOneWidget);
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    expect(find.text(names[2]), findsOneWidget);
    expect((await history()).days, isEmpty);
    await tap(tester, 'Finish');
    expect(find.text('A lovely moment together.'), findsOneWidget);
    expect(find.textContaining('Saved on this device.'), findsOneWidget);
    final entry = (await history()).entries.single;
    expect(entry.activities, [MomentActivity.todaysPictures]);

    // The same three again, from the first.
    await tap(tester, 'Look again');
    expect(find.text(names[0]), findsOneWidget);
  });

  testWidgets('Back halfway returns, saves nothing and starts over', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Next');
    await tester.tap(find.text('Themes'));
    await settle(tester);
    expect(find.text('opener'), findsOneWidget);
    expect((await history()).days, isEmpty);
    await tap(tester, 'opener');
    expect(find.text('Today’s pictures · 1 of 3'), findsOneWidget);
    expect(find.text(names[0]), findsOneWidget);
  });

  testWidgets('a day that cannot be saved is said, and nothing changes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'wellbeing.momentDays.v1': 'x'});
    await open(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    await tap(tester, 'Finish');
    expect(
      find.text('This day could not be saved. Nothing was changed.'),
      findsOneWidget,
    );
    expect(find.textContaining('Saved on this device.'), findsNothing);
    await tap(tester, 'Home');
    expect(find.text('opener'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.get('wellbeing.momentDays.v1'), 'x');
  });

  testWidgets('opened from the carer area it ends with Done', (tester) async {
    var done = 0;
    await open(tester, onDone: () => done++);
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    await tap(tester, 'Finish');
    expect(find.text('Home'), findsNothing);
    await tap(tester, 'Done');
    expect(done, 1);
  });

  test('the ideas come from each theme and are never the same twice', () {
    for (var d = 0; d < 400; d++) {
      final scenes = momentsDailyScenes(
        _day.add(Duration(days: d)),
        momentsScenes,
      );
      final ideas = momentsDailyIdeas(scenes);
      expect(ideas.toSet(), hasLength(3));
      for (final (i, scene) in scenes.indexed) {
        expect(scene.theme.ideas, contains(ideas[i]));
      }
    }
  });

  testWidgets('no question when the carer turned ideas off', (tester) async {
    await const ConversationIdeasStore().save(enabled: false);
    await open(tester);
    expect(find.byType(MomentsPromptBox), findsNothing);
    await const ConversationIdeasStore().save(enabled: true);
  });

  testWidgets('iPad on its side: Next stays put when the question is hidden', (
    tester,
  ) async {
    await open(tester, size: const Size(1210, 834));
    final before = tester.getRect(find.text('Next'));
    await tap(tester, 'Hide');
    expect(tester.getRect(find.text('Next')), before);
  });

  testWidgets('iPhone SE: everything on the picture screen is in view', (
    tester,
  ) async {
    await open(tester, size: const Size(375, 667));
    await tap(tester, 'Next');
    for (final label in ['Themes', 'Next', 'Hide']) {
      expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
    }
  });

  for (final size in const [
    Size(320, 568),
    Size(375, 667),
    Size(390, 844),
    Size(834, 1210),
    Size(1210, 834),
  ]) {
    for (final locale in const [Locale('de'), Locale('ar')]) {
      testWidgets('holds at 200% text at $size in $locale', (tester) async {
        await open(tester, size: size, textScale: 2, locale: locale);
        expect(tester.takeException(), isNull);
        expect(find.byType(MomentsStepButtons), findsOneWidget);
      });
    }
  }
}
