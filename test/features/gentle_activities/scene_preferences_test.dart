import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_home_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pages.dart';
import 'package:golden_moments/features/gentle_activities/presentation/today_session_page.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ScenePreferencesStore _store = ScenePreferencesStore();
const String _key = ScenePreferences.storageKey;

String _record({List<String> favorites = const [], List<String>? hidden}) =>
    jsonEncode({'v': 1, 'favorites': favorites, 'hidden': hidden ?? []});

MomentsScene _scene(String id) => momentsScenes.firstWhere((s) => s.id == id);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('nothing saved: every painted scene is used', () async {
    final load = await _store.load();
    expect(load.readable, isTrue);
    expect(momentsUsableScenes(load.preferences), momentsScenes);
  });

  test('choices are kept, and a hidden favorite gets its heart back', () async {
    final pond = _scene('garden-pond');
    await _store.setFavorite(pond, favorite: true);
    await _store.setHidden(pond, hide: true);
    var now = (await _store.load()).preferences;
    expect(now.isHidden(pond), isTrue);
    expect(now.isFavorite(pond), isFalse);
    expect(momentsUsableScenes(now), isNot(contains(pond)));
    await _store.setHidden(pond, hide: false);
    now = (await _store.load()).preferences;
    expect(now.isFavorite(pond), isTrue);
    expect(momentsUsableScenes(now), contains(pond));
  });

  test('quick taps all count', () async {
    await Future.wait([
      for (final scene in momentsScenes.take(10))
        _store.setFavorite(scene, favorite: true),
      _store.setHidden(momentsScenes[20], hide: true),
    ]);
    final now = (await _store.load()).preferences;
    expect(now.favorites, hasLength(10));
    expect(now.hidden, {momentsScenes[20].id});
  });

  test('hiding stops at four scenes, and showing always works', () async {
    final results = [
      for (final scene in momentsScenes)
        await _store.setHidden(scene, hide: true),
    ];
    expect(
      results.where((r) => r == ScenePreferencesChange.saved),
      hasLength(momentsScenes.length - momentsMinShownScenes),
    );
    expect(results.last, ScenePreferencesChange.tooFewLeft);
    final now = (await _store.load()).preferences;
    expect(momentsUsableScenes(now), hasLength(momentsMinShownScenes));
    expect(momentsMayHideScene(now), isFalse);
    // Hiding one that is already hidden is not a new one.
    expect(
      await _store.setHidden(momentsScenes.first, hide: true),
      ScenePreferencesChange.saved,
    );
    expect(
      await _store.setHidden(momentsScenes.first, hide: false),
      ScenePreferencesChange.saved,
    );
  });

  for (final (name, raw) in <(String, Object)>[
    ('not JSON', '{"v":1,'),
    ('a newer version', '{"v":2,"favorites":[],"hidden":[]}'),
    ('a damaged list', '{"v":1,"favorites":[],"hidden":"garden-pond"}'),
    ('a damaged entry', '{"v":1,"favorites":[],"hidden":["garden-pond",7]}'),
    ('another type', 5),
  ]) {
    test('a record that cannot be read is kept: $name', () async {
      SharedPreferences.setMockInitialValues({_key: raw});
      expect((await _store.load()).readable, isFalse);
      expect(
        await _store.setFavorite(momentsScenes.first, favorite: true),
        ScenePreferencesChange.failed,
      );
      expect(
        await _store.setHidden(momentsScenes.first, hide: true),
        ScenePreferencesChange.failed,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.get(_key), raw);
      // Only the carer's own answer clears it; then choices save again.
      expect(await _store.clear(), isTrue);
      expect((await _store.load()).readable, isTrue);
      expect(
        await _store.setHidden(momentsScenes.first, hide: true),
        ScenePreferencesChange.saved,
      );
    });
  }

  test('ids this version does not know are kept', () async {
    SharedPreferences.setMockInitialValues({
      _key: _record(hidden: ['garden-moon']),
    });
    await _store.setFavorite(momentsScenes.first, favorite: true);
    expect((await _store.load()).preferences.hidden, {'garden-moon'});
  });

  test('Start never picks a hidden scene, even when a loved theme is '
      'hidden', () {
    final garden = {
      for (final scene in momentsScenesOf(momentsThemes.first)) scene.id,
    };
    final usable = momentsUsableScenes(ScenePreferences(hidden: garden));
    final random = Random(1);
    for (var i = 0; i < 200; i++) {
      final picked = pickMomentsScene(
        interests: [momentsThemes.first.id],
        random: random,
        scenes: usable,
      );
      expect(garden, isNot(contains(picked.id)));
    }
  });

  testWidgets('the scene list leaves out hidden scenes and empty themes', (
    tester,
  ) async {
    final garden = momentsScenesOf(momentsThemes.first);
    final kitchen = momentsScenesOf(momentsThemes[1]);
    SharedPreferences.setMockInitialValues({
      _key: _record(hidden: [for (final s in garden) s.id, kitchen.first.id]),
    });
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MomentsThemePickerPage(
          activity: MomentsThemeActivity.lookTogether,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final view = tester.widget<MomentsSceneListView>(
      find.byType(MomentsSceneListView),
    );
    expect(view.themes, isNot(contains(momentsThemes.first)));
    expect(view.themes, contains(momentsThemes[1]));
    expect(view.scenesOf(momentsThemes[1]), isNot(contains(kitchen.first)));
    expect(find.byKey(ValueKey('scene-${garden.first.id}')), findsNothing);
  });

  testWidgets('Home offers Start, not Continue, once the scene of an '
      'unfinished session is hidden, and Start skips every hidden scene', (
    tester,
  ) async {
    final shown = {'music-cafe', 'music-square', 'music-hall', 'work-farm'};
    SharedPreferences.setMockInitialValues({
      MomentsFirstRunStore.doneKey: true,
      MomentsFirstRunStore.interestsKey: ['garden'],
      _key: _record(
        hidden: [
          for (final s in momentsScenes)
            if (!shown.contains(s.id)) s.id,
        ],
      ),
    });
    await const TodayProgressStore().save(
      const TodayProgress(TodayStep.round2, sceneId: 'garden-pond', seed: 3),
    );
    // The loading dots loop, so this never settles; pictures decode in real
    // time.
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GentleHomePage(),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Continue'), findsNothing);
    await tester.tap(find.text('Start'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final page = tester.widget<TodaySessionPage>(find.byType(TodaySessionPage));
    expect(page.resume, isNull);
    expect(shown, contains(page.scene?.id));
  }, skip: !gmRedesign);
}
