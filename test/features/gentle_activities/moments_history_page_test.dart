import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_history_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_play_page.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const String _key = 'wellbeing.momentDays.v1';
const String _days =
    '{"v":2,"days":{"2026-12-25":["todays_pictures"],'
    '"2026-12-19":["todays_session","daily_moment"],'
    '"2026-12-17":["daily_moment"],"2026-11-29":["family_photos"]}}';

/// A store whose clearing does not work.
class _StuckStore extends MomentHistoryStore {
  const new();

  @override
  Future<bool> clear() async => false;
}

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(
    WidgetTester tester, {
    MomentHistoryStore store = const MomentHistoryStore(),
    Size size = const Size(390, 844),
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) => pumpCarer(
    tester,
    MomentsHistoryPage(store: store),
    size: size,
    textScale: textScale,
    locale: locale,
  );

  testWidgets('lists the days by month, newest first, with the activities', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({_key: _days});
    await open(tester);
    final rows = tester.widgetList<MomentsCarerRow>(
      find.byType(MomentsCarerRow),
    );
    expect(
      [for (final row in rows) (row.title, row.subtitle)],
      [
        ('Friday, December 25', 'Today’s pictures'),
        ('Saturday, December 19', 'Today’s session · Daily moment'),
        ('Thursday, December 17', 'Daily moment'),
        ('Sunday, November 29', 'Family photos'),
      ],
    );
    expect(rows.every((row) => row.onTap == null), isTrue);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
  });

  testWidgets('dates are in the language of the app', (tester) async {
    SharedPreferences.setMockInitialValues({_key: _days});
    await open(tester, locale: const Locale('de'));
    expect(find.text('Samstag, 19. Dezember'), findsOneWidget);
    // Yoruba has no date names in the app: a full date rather than an error.
    await open(tester, locale: const Locale('yo'));
    expect(tester.takeException(), isNull);
    expect(find.byType(MomentsCarerRow), findsNWidgets(4));
  });

  testWidgets('nothing saved: says so, with nothing to clear', (tester) async {
    await open(tester);
    expect(find.textContaining('No days yet.'), findsOneWidget);
    expect(find.text('Clear this history'), findsNothing);
  });

  testWidgets('clearing asks first; Cancel keeps every day', (tester) async {
    SharedPreferences.setMockInitialValues({_key: _days});
    await open(tester);
    await tester.ensureVisible(find.text('Clear this history'));
    await tester.tap(find.text('Clear this history'));
    await tester.pumpAndSettle();
    expect(find.textContaining('This cannot be undone.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Saturday, December 19'), findsOneWidget);

    await tester.tap(find.text('Clear this history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear this history').last);
    await tester.pumpAndSettle();
    expect(find.text('History cleared.'), findsOneWidget);
    expect(find.textContaining('No days yet.'), findsOneWidget);
    expect((await const MomentHistoryStore().load()).days, isEmpty);
  });

  testWidgets('clearing that fails keeps the days and says so', (tester) async {
    SharedPreferences.setMockInitialValues({_key: _days});
    await open(tester, store: const _StuckStore());
    await tester.ensureVisible(find.text('Clear this history'));
    await tester.tap(find.text('Clear this history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear this history').last);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('The history could not be cleared.'),
      findsOneWidget,
    );
    expect(find.text('Saturday, December 19'), findsOneWidget);
    expect(find.text('Clear this history'), findsOneWidget);
  });

  testWidgets('a record that cannot be read is explained, and cleared only '
      'after asking', (tester) async {
    SharedPreferences.setMockInitialValues({_key: '{"v":9}'});
    await open(tester);
    expect(find.textContaining('cannot be read, so nothing'), findsOneWidget);
    expect(find.textContaining('No days yet'), findsNothing);
    await tester.tap(find.text('Clear this history'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('including days you cannot see here'),
      findsOneWidget,
    );
    expect((await SharedPreferences.getInstance()).get(_key), '{"v":9}');
    await tester.tap(find.text('Clear this history').last);
    await tester.pumpAndSettle();
    expect(find.text('History cleared.'), findsOneWidget);
  });

  for (final size in carerSizes) {
    testWidgets('holds at 200% text at $size', (tester) async {
      SharedPreferences.setMockInitialValues({_key: _days});
      await open(tester, size: size, textScale: 2);
      expect(tester.takeException(), isNull);
      expectNoAllCapsText(tester);
    });
  }

  group('finishing an activity records the day with its name', () {
    final scene = momentsScenes.firstWhere((s) => s.id == 'garden-cottage');
    for (final (activity, today, name) in [
      (MomentsThemeActivity.picturePairs, false, MomentActivity.picturePairs),
      (MomentsThemeActivity.lookTogether, false, MomentActivity.lookTogether),
      (MomentsThemeActivity.picturePairs, true, MomentActivity.todaysSession),
    ]) {
      testWidgets(name.id, (tester) async {
        await pumpCarer(
          tester,
          MomentsScenePlayPage(
            scene: scene,
            activity: activity,
            initial: MomentsSceneStep.moment2,
            progressStore: today ? const TodayProgressStore() : null,
            onPlayAnother: today ? () {} : null,
            clock: () => DateTime(2026, 12, 19, 15),
          ),
          settle: false,
        );
        Future<void> tapNext(String label) async {
          await tester.ensureVisible(find.text(label));
          await tester.tap(find.text(label));
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 300));
          }
        }

        final looking = activity == MomentsThemeActivity.lookTogether;
        await tapNext(looking ? 'Next' : 'Next round');
        // Leaving before the end records nothing.
        expect((await const MomentHistoryStore().load()).days, isEmpty);
        await tapNext(
          today
              ? 'That’s all for today'
              : looking
              ? 'Finish'
              : 'Done',
        );
        final entry = (await const MomentHistoryStore().load()).entries.single;
        expect(entry.day, DateTime(2026, 12, 19));
        expect(entry.activities, [name]);
      });
    }
  });
}
