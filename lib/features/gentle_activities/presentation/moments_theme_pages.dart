import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_play_page.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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

/// "Choose a scene" for [activity] (`GM_REDESIGN`): every theme with its
/// six scenes in one list; a scene opens Picture pairs or Look together of
/// that scene, in three rounds.
///
/// The themes the carer said they enjoy come first (first run or carer area ›
/// Their interests), then the rest in the usual order.
class MomentsThemePickerPage extends StatefulWidget {
  const new({
    required this.activity,
    super.key,
    this.store = const MomentsFirstRunStore(),
    this.scenePreferencesStore = const ScenePreferencesStore(),
    this.scenesOf = momentsScenesOf,
    this.onDone,
  });

  final MomentsThemeActivity activity;
  final MomentsFirstRunStore store;

  /// Opened from the carer area: what "Done" at the end does.
  final VoidCallback? onDone;

  /// Which scenes the carer has hidden; they are not in the list.
  final ScenePreferencesStore scenePreferencesStore;

  /// The scenes of a theme; replaceable in tests.
  final List<MomentsScene> Function(MomentsTheme) scenesOf;

  @override
  State<MomentsThemePickerPage> createState() => _MomentsThemePickerPageState();
}

class _MomentsThemePickerPageState extends State<MomentsThemePickerPage> {
  /// Starts from what Home already read, so the first frame is in order.
  List<String> _interests = MomentsFirstRunStore.lastKnownInterests;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Null until read, so a hidden scene never shows for a moment.
  ScenePreferences? _choices;

  Future<void> _load() async {
    final saved = await widget.store.loadInterests();
    final choices = await widget.scenePreferencesStore.load();
    if (!mounted) return;
    setState(() {
      _interests = saved;
      _choices = choices.preferences;
    });
  }

  List<MomentsScene> _shown(MomentsTheme theme) => [
    for (final scene in widget.scenesOf(theme))
      if (!(_choices?.isHidden(scene) ?? false)) scene,
  ];

  void _choose(BuildContext context, MomentsScene scene) {
    Navigator.of(context).push(
      MomentsPlayerRoute<void>(
        builder: (_) => MomentsScenePlayPage(
          scene: scene,
          activity: widget.activity,
          onDone: widget.onDone,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _inPlayerTheme(
      context,
      MomentsSceneListView(
        activity: widget.activity,
        themes: _choices == null
            ? const []
            : [
                // A theme with every scene hidden has nothing to offer.
                for (final theme in momentsThemesInterestsFirst(
                  momentsThemes,
                  _interests,
                ))
                  if (_shown(theme).isNotEmpty) theme,
              ],
        scenesOf: _shown,
        favorites: [
          for (final theme in momentsThemes)
            for (final scene in _shown(theme))
              if (scene.ready && (_choices?.isFavorite(scene) ?? false)) scene,
        ],
        onBack: () => Navigator.of(context).pop(),
        onChoose: (scene) => _choose(context, scene),
      ),
    );
  }
}
