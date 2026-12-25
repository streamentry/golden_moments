import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/conversation_ideas_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/models/gentle_board.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_carer_settings_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_look_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_pairs_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_play_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_today_views.dart';
import 'package:golden_moments/features/gentle_activities/presentation/today_session_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments_carer_harness.dart';

const _store = ConversationIdeasStore();
const _key = 'moments_conversation_ideas_v1';

const _pictures = [
  ActivityPicture(id: 'rose', label: 'Rose', icon: Icons.local_florist),
  ActivityPicture(id: 'hat', label: 'Hat', icon: Icons.face),
];

Future<void> _pumpPlayer(WidgetTester tester, Widget home) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.player,
      ),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

/// As [_pumpPlayer], for a screen with a painted scene: the picture decodes
/// in real time before its fade can finish.
Future<void> _pumpScene(WidgetTester tester, Widget home) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: gmBuildMomentsTheme(
        highContrast: false,
        area: GmMomentsArea.player,
      ),
      home: home,
    ),
  );
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: gmMDurationTransition));
  }
}

Widget _pairs({required bool showIdeas}) => MomentsPairsView(
  board: GentleBoard([for (final p in _pictures) p.id]),
  pictures: {for (final p in _pictures) p.id: p},
  keepVisible: true,
  idea: 'What catches your eye?',
  ideaOpen: true,
  onTile: (_) {},
  onTakeBreak: () {},
  onToggleIdea: () {},
  onPlayAgain: () {},
  onDone: () {},
  showIdeas: showIdeas,
);

Widget _look({required bool showIdeas}) => MomentsLookView(
  themeName: 'In the garden',
  themeShortName: 'garden',
  themeScene: const AssetImage('assets/images/moments/scene_home.jpg'),
  pictures: momentsThemes.first.pictures.take(3).toList(),
  onBack: () {},
  onChooseAnother: () {},
  onGoHome: () {},
  showIdeas: showIdeas,
);

Widget _moment({required bool showIdeas}) => Builder(
  builder: (context) => MomentsPictureMomentView(
    scene: momentsRosesScene,
    roundLabel: context.l10n.momentsRoundOf(1, 3),
    title: context.l10n.momentsRosesTogether,
    idea: context.l10n.momentsIdeaRoses,
    primaryLabel: context.l10n.momentsNextRound,
    primaryIcon: GmMIcon.arrowRight,
    onPrimary: () {},
    onTakeBreak: () {},
    showIdeas: showIdeas,
  ),
);

final Finder _box = find.text('Conversation idea');

void main() {
  setUpAll(loadMomentsFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ConversationIdeasStore.lastKnown = true;
  });

  group('ConversationIdeasStore', () {
    test('is on by default', () async {
      expect(await _store.load(), isTrue);
    });

    test('round-trips under its own key', () async {
      expect(await _store.save(enabled: false), isTrue);
      expect(await _store.load(), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(_key), isFalse);
      expect(await _store.save(enabled: true), isTrue);
      expect(await _store.load(), isTrue);
    });

    test('never throws: a value of the wrong kind leaves the box on', () async {
      SharedPreferences.setMockInitialValues({_key: 'nonsense'});
      expect(await _store.load(), isTrue);
    });

    test('remembers the last value read or saved for play screens', () async {
      // A play screen starts from lastKnown, so an "off" box never flashes.
      SharedPreferences.setMockInitialValues({
        ConversationIdeasStore.storageKey: false,
      });
      await const ConversationIdeasStore().load();
      expect(ConversationIdeasStore.lastKnown, isFalse);
      await const ConversationIdeasStore().save(enabled: true);
      expect(ConversationIdeasStore.lastKnown, isTrue);
    });

    test('touches no other saved key', () async {
      SharedPreferences.setMockInitialValues({'gm.gentle.preferences': '{}'});
      await _store.save(enabled: false);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {'gm.gentle.preferences', _key});
      expect(prefs.getString('gm.gentle.preferences'), '{}');
    });
  });

  group('Conversation ideas page', () {
    testWidgets('shows one switch, on by default, with its line', (
      tester,
    ) async {
      await pumpCarer(tester, const MomentsConversationIdeasPage());
      expect(find.text('Conversation ideas'), findsOneWidget);
      expect(find.text('Show conversation ideas'), findsOneWidget);
      expect(
        find.text('A short question under the game, for you to ask out loud.'),
        findsOneWidget,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    });

    testWidgets('turning it off is saved', (tester) async {
      await pumpCarer(tester, const MomentsConversationIdeasPage());
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(await _store.load(), isFalse);
    });

    testWidgets('opens showing the saved choice', (tester) async {
      await _store.save(enabled: false);
      await pumpCarer(tester, const MomentsConversationIdeasPage());
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    });

    testWidgets('Vietnamese copy is used', (tester) async {
      await pumpCarer(
        tester,
        const MomentsConversationIdeasPage(),
        locale: const Locale('vi'),
      );
      expect(find.text('Hiện gợi ý trò chuyện'), findsOneWidget);
      expect(
        find.text('Một câu hỏi ngắn dưới trò chơi, để bạn hỏi thành lời.'),
        findsOneWidget,
      );
    });

    for (final size in carerSizes) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('no overflow at ${size.width}x${size.height} ×$scale', (
          tester,
        ) async {
          await pumpCarer(
            tester,
            const MomentsConversationIdeasPage(),
            size: size,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('in play', () {
    testWidgets('Picture pairs shows the box, and hides it when off', (
      tester,
    ) async {
      await _pumpPlayer(tester, _pairs(showIdeas: true));
      expect(_box, findsOneWidget);
      await _pumpPlayer(tester, _pairs(showIdeas: false));
      expect(_box, findsNothing);
      expect(find.text('What catches your eye?'), findsNothing);
    });

    testWidgets('Look together hides the box when off', (tester) async {
      await _pumpPlayer(tester, _look(showIdeas: true));
      expect(_box, findsOneWidget);
      await _pumpPlayer(tester, _look(showIdeas: false));
      expect(_box, findsNothing);
      // Previous and Next stay.
      expect(find.text('Next'), findsOneWidget);
    });

    testWidgets('a picture moment hides the box when off', (tester) async {
      await _pumpPlayer(tester, _moment(showIdeas: true));
      expect(_box, findsOneWidget);
      await _pumpPlayer(tester, _moment(showIdeas: false));
      expect(_box, findsNothing);
      expect(find.text('Next round'), findsOneWidget);
    });

    testWidgets('a scene reads the saved choice when it opens', (tester) async {
      final scene = momentsScenes.firstWhere((s) => s.ready);
      await _pumpScene(
        tester,
        MomentsScenePlayPage(
          scene: scene,
          activity: MomentsThemeActivity.lookTogether,
        ),
      );
      expect(_box, findsOneWidget);
      await _store.save(enabled: false);
      await _pumpScene(
        tester,
        MomentsScenePlayPage(
          key: UniqueKey(),
          scene: scene,
          activity: MomentsThemeActivity.lookTogether,
        ),
      );
      expect(_box, findsNothing);
    });

    testWidgets('the Today session reads it for its picture moments', (
      tester,
    ) async {
      await _pumpScene(
        tester,
        const TodaySessionPage(
          resume: TodayProgress(TodayStep.moment1, sceneId: 'garden-cottage'),
        ),
      );
      expect(_box, findsOneWidget);
      await _store.save(enabled: false);
      await _pumpScene(
        tester,
        TodaySessionPage(
          key: UniqueKey(),
          resume: const TodayProgress(
            TodayStep.look3,
            sceneId: 'garden-cottage',
          ),
        ),
      );
      expect(_box, findsNothing);
      expect(find.text('That’s all for today'), findsOneWidget);
    });
  });
}
