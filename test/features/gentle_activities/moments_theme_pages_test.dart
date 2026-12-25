import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_daily.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_scaffold.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_family_photos_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_play_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'coming_soon_scene.dart';
import 'moments_carer_harness.dart';

Widget _app(Widget Function(BuildContext) open) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: open)),
          child: const Text('Home'),
        ),
      ),
    ),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  Widget Function(BuildContext) open,
) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(open));
  await tester.tap(find.text('Home'));
  await tester.pumpAndSettle();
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
}

/// Scrolls [text] into view first: the button sits under the picture.
Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pump();
  await tester.tap(find.text(text));
}

Future<void> _list(WidgetTester tester, MomentsThemeActivity activity) => _pump(
  tester,
  (_) => MomentsThemePickerPage(
    activity: activity,
    // Every real scene is painted; one stands in for "not yet".
    scenesOf: scenesWithComingSoon('seaside-beach'),
  ),
);

Future<void> _tapScene(WidgetTester tester, String name) async {
  await tester.scrollUntilVisible(find.text(name), 200);
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await _settle(tester);
}

final MomentsScene _cottage = momentsScenes.firstWhere(
  (s) => s.id == 'garden-cottage',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MomentsFirstRunStore.lastKnownInterests = const [];
  });

  testWidgets('opened from the carer area, it ends with Done, which returns '
      'to the page that opened it', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => openActivityFromCarer(
              context,
              (_, done) => MomentsThemePickerPage(
                activity: MomentsThemeActivity.lookTogether,
                onDone: done,
              ),
            ),
            child: const Text('Plan my day'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Plan my day'));
    await tester.pumpAndSettle();
    for (final next in ['Themes', 'Done']) {
      await _tapScene(tester, 'Cottage garden');
      for (final step in ['Next', 'Next', 'Finish']) {
        await _tapText(tester, step);
        await _settle(tester);
      }
      expect(find.text('Home'), findsNothing);
      await _tapText(tester, next);
      await tester.pumpAndSettle();
    }
    expect(find.text('Plan my day'), findsOneWidget);
    expect(find.byType(MomentsThemePickerPage), findsNothing);
  });

  testWidgets("opened from the carer area, today's pictures end with Done "
      'too', (tester) async {
    await _pump(
      tester,
      (_) => Builder(
        builder: (context) => TextButton(
          onPressed: () => openActivityFromCarer(
            context,
            (_, done) => MomentsThemePickerPage(
              activity: MomentsThemeActivity.lookTogether,
              onDone: done,
            ),
          ),
          child: const Text('Plan my day'),
        ),
      ),
    );
    await _tapText(tester, 'Plan my day');
    await _settle(tester);
    await _tapText(tester, 'Today’s pictures');
    await _settle(tester);
    for (final step in ['Next', 'Next', 'Finish']) {
      await _tapText(tester, step);
      await _settle(tester);
    }
    expect(find.text('Home'), findsNothing);
    await _tapText(tester, 'Done');
    await tester.pumpAndSettle();
    expect(find.text('Plan my day'), findsOneWidget);
    expect(find.byType(MomentsThemePickerPage), findsNothing);
  });

  testWidgets('Look together walks a scene in three pictures, in the player '
      'theme', (tester) async {
    await _list(tester, MomentsThemeActivity.lookTogether);
    expect(find.text('Choose pictures'), findsOneWidget);
    await _tapScene(tester, 'Cottage garden');

    expect(find.text('In the garden · 1 of 3'), findsOneWidget);
    expect(find.text('Rose, wheelbarrow and butterfly'), findsOneWidget);
    final theme = Theme.of(tester.element(find.text('Next')));
    expect(
      theme.colorScheme.surface,
      gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.player,
      ).colorScheme.surface,
    );
    await _tapText(tester, 'Next');
    await _settle(tester);
    expect(find.text('In the garden · 2 of 3'), findsOneWidget);
    expect(find.text('Birdhouse, garden bench and foxgloves'), findsOneWidget);
    // Previous goes back.
    final previous = find.byWidgetPredicate(
      (w) => w is MomentsRoundIconButton && w.label == 'Previous',
    );
    await tester.ensureVisible(previous);
    await tester.pump();
    await tester.tap(previous);
    await _settle(tester);
    expect(find.text('Rose, wheelbarrow and butterfly'), findsOneWidget);
    expect(tester.widget<MomentsRoundIconButton>(previous).onTap, isNull);
    await _tapText(tester, 'Next');
    await _settle(tester);
    await _tapText(tester, 'Next');
    await _settle(tester);
    expect(find.text('In the garden · 3 of 3'), findsOneWidget);
    expect(find.text('Cottage garden'), findsOneWidget);
    await _tapText(tester, 'Finish');
    await _settle(tester);

    // The end: the two corners with their things and three ways on.
    // One whole sentence for this scene's time of day and theme.
    expect(find.text('A lovely afternoon in the garden.'), findsOneWidget);
    expect(find.text('Rose, wheelbarrow and butterfly'), findsOneWidget);
    await _tapText(tester, 'Look again');
    await _settle(tester);
    expect(find.text('In the garden · 1 of 3'), findsOneWidget);
    // Themes is the way out at any picture.
    await _tapText(tester, 'Themes');
    await tester.pumpAndSettle();
    expect(find.text('Choose pictures'), findsOneWidget);
  });

  testWidgets('Look closer shows a painted picture alone, without Hide', (
    tester,
  ) async {
    await _list(tester, MomentsThemeActivity.lookTogether);
    await _tapScene(tester, 'Cottage garden');
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is MomentsRoundIconButton && w.label == 'Look closer',
      ),
    );
    await _settle(tester);
    expect(find.byType(MomentsPhotoCloser), findsOneWidget);
    expect(find.text('Hide this picture'), findsNothing);
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is MomentsRoundIconButton && w.label == 'Close',
      ),
    );
    await _settle(tester);
    expect(find.text('In the garden · 1 of 3'), findsOneWidget);
  });

  testWidgets('Home at the end of a scene goes to the first screen', (
    tester,
  ) async {
    await _list(tester, MomentsThemeActivity.lookTogether);
    await _tapScene(tester, 'Orchard');
    for (final step in ['Next', 'Next', 'Finish']) {
      await _tapText(tester, step);
      await _settle(tester);
    }
    await _tapText(tester, 'Home');
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Choose pictures'), findsNothing);
  });

  group("Today's pictures in the list", () {
    testWidgets('are the first choice of Look together and open in one tap', (
      tester,
    ) async {
      await _list(tester, MomentsThemeActivity.lookTogether);
      final card = find.byType(MomentsTodayTile);
      final first = (await const DailyMomentStore().peek(DateTime.now())).first;
      expect(tester.widget<MomentsTodayTile>(card).image, first.corner1);
      expect(find.text('New every day'), findsOneWidget);
      expect(
        tester.getRect(card).bottom,
        lessThan(tester.getRect(find.byType(MomentsThemeCard).first).top),
      );
      await tester.tap(card);
      await _settle(tester);
      expect(find.text('Today’s pictures · 1 of 3'), findsOneWidget);
      await _tapText(tester, 'Themes');
      await tester.pumpAndSettle();
      expect(find.text('Choose pictures'), findsOneWidget);
    });

    testWidgets('are not in the list of Picture pairs', (tester) async {
      await _list(tester, MomentsThemeActivity.picturePairs);
      expect(find.byType(MomentsTodayTile), findsNothing);
      expect(find.text('Choose a scene'), findsOneWidget);
    });

    for (final size in const [
      Size(320, 568),
      Size(375, 667),
      Size(402, 874),
      Size(834, 1210),
      Size(1210, 834),
    ]) {
      for (final code in ['en', 'de', 'ar']) {
        testWidgets('hold at 100% and 200% text at $size in $code', (
          tester,
        ) async {
          for (final scale in [1.0, 2.0]) {
            await tester.pumpWidget(const SizedBox());
            await pumpCarer(
              tester,
              const MomentsThemePickerPage(
                activity: MomentsThemeActivity.lookTogether,
              ),
              size: size,
              textScale: scale,
              locale: Locale(code),
            );
            expect(tester.takeException(), isNull, reason: '$scale');
            final card = tester.getRect(find.byType(MomentsTodayTile));
            expect(card.left, greaterThanOrEqualTo(0));
            expect(card.right, lessThanOrEqualTo(size.width));
            // In view without scrolling.
            expect(card.top, lessThan(size.height));
          }
        });
      }
    }
  });

  testWidgets("a reminder opens the day's pictures, with Home as the way "
      'out', (tester) async {
    await _pump(tester, (_) => const MomentsReminderPictures());
    await _settle(tester);
    expect(find.text('Today’s pictures · 1 of 3'), findsOneWidget);
    expect(find.text('Themes'), findsNothing);
    for (final step in ['Next', 'Next', 'Finish']) {
      await _tapText(tester, step);
      await _settle(tester);
    }
    await _tapText(tester, 'Themes');
    await _settle(tester);
    expect(find.text('Choose pictures'), findsOneWidget);
    // Home from that list is Home, not the pictures again.
    await _tapText(tester, 'Home');
    await tester.pumpAndSettle();
    expect(find.byType(MomentsReminderPictures), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('a scene not painted yet cannot be opened', (tester) async {
    await _list(tester, MomentsThemeActivity.picturePairs);
    final card = find.byKey(const ValueKey('scene-seaside-beach'));
    await tester.scrollUntilVisible(card, 200);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: card, matching: find.text('Coming soon')),
      findsOneWidget,
    );
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.text('Choose a scene'), findsOneWidget);
  });

  testWidgets('Back on the list returns Home', (tester) async {
    await _list(tester, MomentsThemeActivity.picturePairs);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  group('Picture pairs of a scene', () {
    final rounds = <(String, List<String>)>[];
    late VoidCallback finish;

    Widget page() => MomentsScenePlayPage(
      scene: _cottage,
      activity: MomentsThemeActivity.picturePairs,
      seed: 5,
      pairsBuilder:
          (
            context, {
            required sessionKey,
            required pictures,
            required roundLabel,
            required onRoundFinished,
          }) {
            rounds.add((sessionKey, [for (final p in pictures) p.id]));
            finish = onRoundFinished;
            return Scaffold(body: Text('pairs $roundLabel'));
          },
    );

    setUp(rounds.clear);

    const names = {
      'rose': 'Rose',
      'wheelbarrow': 'Wheelbarrow',
      'butterfly': 'Butterfly',
      'birdhouse': 'Birdhouse',
      'garden-bench': 'Garden bench',
      'foxgloves': 'Foxgloves',
    };

    /// "Rose and wheelbarrow" for two ids.
    String two(List<String> ids) =>
        '${names[ids[0]]} and ${names[ids[1]]!.toLowerCase()}';

    testWidgets('left things, first corner, right things, second corner, '
        'the whole scene, the end', (tester) async {
      await _pump(tester, (_) => page());
      expect(find.text('pairs Round 1 of 3'), findsOneWidget);
      expect(rounds.last.$1, 'scene-garden-cottage-1');
      // Two of the three left things (the carer's 2 pairs), in scene order.
      final left = rounds.last.$2;
      expect(left, hasLength(2));
      expect(['rose', 'wheelbarrow', 'butterfly'], containsAll(left));
      finish();
      await _settle(tester);
      expect(find.text('${two(left)} are together again.'), findsOneWidget);
      await _tapText(tester, 'Next round');
      await _settle(tester);
      expect(find.text('pairs Round 2 of 3'), findsOneWidget);
      expect(rounds.last.$1, 'scene-garden-cottage-2');
      final right = rounds.last.$2;
      expect(right, hasLength(2));
      expect(['birdhouse', 'garden-bench', 'foxgloves'], containsAll(right));
      finish();
      await _settle(tester);
      expect(find.text('${two(right)} are together again.'), findsOneWidget);
      await _tapText(tester, 'Next round');
      await _settle(tester);
      expect(find.text('Round 3 of 3'), findsOneWidget);
      // Not a Today session: the last step is simply Done.
      expect(find.text('That’s all for today'), findsNothing);
      await _tapText(tester, 'Done');
      await _settle(tester);
      expect(find.text('Choose another scene'), findsOneWidget);
      // The end names the same things as the corners did.
      expect(find.text(two(left)), findsOneWidget);
      expect(find.text(two(right)), findsOneWidget);
    });

    testWidgets('with three pairs chosen, all three things are named', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        GentlePreferences.storageKey: jsonEncode(
          const GentlePreferences(pairs: 3).toJson(),
        ),
      });
      await _pump(tester, (_) => page());
      finish();
      await _settle(tester);
      expect(
        find.text('Rose, wheelbarrow and butterfly are together again.'),
        findsOneWidget,
      );
    });

    testWidgets('six pairs chosen still names the three a round has', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        GentlePreferences.storageKey: jsonEncode(
          const GentlePreferences(pairs: 6).toJson(),
        ),
      });
      await _pump(tester, (_) => page());
      finish();
      await _settle(tester);
      expect(
        find.text('Rose, wheelbarrow and butterfly are together again.'),
        findsOneWidget,
      );
    });

    testWidgets('face-down play works in a scene: two things, hidden', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        GentlePreferences.storageKey: jsonEncode(
          const GentlePreferences(keepVisible: false).toJson(),
        ),
      });
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        (_) => MomentsScenePlayPage(
          scene: _cottage,
          activity: MomentsThemeActivity.picturePairs,
          seed: 5,
        ),
      );
      await _settle(tester);
      // 2 pairs = 4 tiles, all face down.
      expect(find.bySemanticsLabel('Hidden picture, tile 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Hidden picture, tile 4'), findsOneWidget);
      expect(find.bySemanticsLabel('Hidden picture, tile 5'), findsNothing);
      handle.dispose();
    });

    testWidgets('nothing moves on by itself', (tester) async {
      await _pump(tester, (_) => page());
      await tester.pump(const Duration(minutes: 5));
      expect(find.text('pairs Round 1 of 3'), findsOneWidget);
      finish();
      await _settle(tester);
      await tester.pump(const Duration(minutes: 5));
      expect(find.text('Next round'), findsOneWidget);
    });

    testWidgets('Take a break comes back to the same corner', (tester) async {
      await _pump(tester, (_) => page());
      final left = rounds.last.$2;
      finish();
      await _settle(tester);
      await tester.tap(find.bySemanticsLabel('Take a break'));
      await _settle(tester);
      await tester.tap(find.text('Continue'));
      await _settle(tester);
      expect(find.text('${two(left)} are together again.'), findsOneWidget);
    });
  });
}
