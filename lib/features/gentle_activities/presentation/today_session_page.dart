import 'dart:async';
import 'dart:math';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_play_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The Today session (`GM_REDESIGN`): Start and Continue on Home, and "Start
/// playing" at the end of the first run.
///
/// Start picks a random painted scene (from the themes the person enjoys,
/// when there are any; see [pickMomentsScene]) and plays it exactly as a
/// scene chosen from the scene list is played: three rounds of Picture pairs
/// with a picture moment after each, then the end. [MomentsScenePlayPage]
/// does the playing and saves the scene, the step and the seed at every tap
/// forward, so Home can offer "Continue" at the same place.
///
/// Back and "Go to home" leave the session saved; "Back to home" at the end
/// has nothing left to save.
class TodaySessionPage extends StatefulWidget {
  const new({
    this.resume,
    this.scene,
    this.store = const TodayProgressStore(),
    this.sessionStore = const GentleSessionStore(),
    this.firstRunStore = const MomentsFirstRunStore(),
    this.scenePreferencesStore = const ScenePreferencesStore(),
    this.scenes = momentsScenes,
    this.random,
    this.pairsBuilder,
    super.key,
  });

  /// The saved session to carry on with. Null, or a record without a scene
  /// (saved before scenes were picked), starts a fresh random scene.
  final TodayProgress? resume;

  /// A fresh session's scene when Home already picked it (its first corner
  /// picture is Home's background); null picks one here. Ignored when
  /// [resume] carries on a saved scene.
  final MomentsScene? scene;
  final TodayProgressStore store;
  final GentleSessionStore sessionStore;

  /// Where the person's interests (theme ids) are read.
  final MomentsFirstRunStore firstRunStore;

  /// Which scenes the carer has hidden.
  final ScenePreferencesStore scenePreferencesStore;

  /// The scenes to pick from; replaceable in tests.
  final List<MomentsScene> scenes;

  /// Replaceable in tests, so the pick is predictable.
  final Random? random;
  final MomentsScenePairsBuilder? pairsBuilder;

  /// Forgets the unfinished session and the boards of its rounds, so the
  /// next one starts at round 1 of a new scene.
  static Future<void> reset({
    TodayProgressStore store = const TodayProgressStore(),
    GentleSessionStore sessionStore = const GentleSessionStore(),
  }) async {
    final saved = await store.load();
    final id = saved?.sceneId;
    if (id != null) {
      for (final round in const [1, 2]) {
        await sessionStore.clear('scene-$id-$round');
      }
    }
    await store.clear();
  }

  @override
  State<TodaySessionPage> createState() => _TodaySessionPageState();
}

class _TodaySessionPageState extends State<TodaySessionPage> {
  MomentsScene? _scene;
  int _seed = 0;
  MomentsSceneStep _step = MomentsSceneStep.round1;

  /// Another scene at the end of one is a new page, not the same one reused.
  int _played = 0;

  late final Random _random = widget.random ?? Random();

  @override
  void initState() {
    super.initState();
    unawaited(_resolve());
  }

  /// Carries on with the saved scene, or picks a new one.
  Future<void> _resolve() async {
    final resume = widget.resume;
    final saved = resume?.sceneId;
    if (resume != null && saved != null) {
      for (final scene in widget.scenes) {
        if (scene.id == saved && scene.ready) {
          setState(() {
            _scene = scene;
            _seed = resume.seed;
            _step = MomentsSceneStep.values.byName(resume.step.name);
          });
          return;
        }
      }
    }
    final chosen = widget.scene;
    await _pick(chosen != null && chosen.ready ? chosen : null);
  }

  /// Starts [chosen], or a scene picked from the interests when null.
  Future<void> _pick([MomentsScene? chosen]) async {
    final scene =
        chosen ??
        pickMomentsScene(
          interests: await widget.firstRunStore.loadInterests(),
          lastSceneId: _scene?.id ?? await widget.store.loadLastScene(),
          random: _random,
          scenes: momentsUsableScenes(
            (await widget.scenePreferencesStore.load()).preferences,
            scenes: widget.scenes,
          ),
        );
    await widget.store.saveLastScene(scene.id);
    if (!mounted) return;
    setState(() {
      _scene = scene;
      _seed = _random.nextInt(1 << 30);
      _step = MomentsSceneStep.round1;
      _played++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scene = _scene;
    if (scene == null) {
      return _inPlayerTheme(context, const Scaffold(body: SizedBox.shrink()));
    }
    return MomentsScenePlayPage(
      key: ValueKey('${scene.id}-$_played'),
      scene: scene,
      activity: MomentsThemeActivity.picturePairs,
      initial: _step,
      seed: _seed,
      progressStore: widget.store,
      sessionStore: widget.sessionStore,
      onPlayAnother: () => unawaited(_pick()),
      pairsBuilder: widget.pairsBuilder,
    );
  }
}

/// The player theme for a pushed Moments screen, following high contrast.
Widget _inPlayerTheme(BuildContext context, Widget child) {
  final highContrast = context.watch<HighContrastSetting?>()?.enabled;
  return Theme(
    data: gmBuildMomentsTheme(
      highContrast: highContrast ?? false,
      area: GmMomentsArea.player,
    ),
    child: child,
  );
}
