import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';

/// Every real scene is painted now, so tests that cover "Coming soon" swap
/// one scene of the catalogue for the same scene not yet ready.
List<MomentsScene> Function(MomentsTheme) scenesWithComingSoon(String id) =>
    (theme) => [
      for (final scene in momentsScenesOf(theme))
        if (scene.id == id)
          MomentsScene(
            id: scene.id,
            themeId: scene.themeId,
            name: scene.name,
            time: scene.time,
            endTitle: scene.endTitle,
            round1: scene.round1,
            round2: scene.round2,
            ready: false,
          )
        else
          scene,
    ];
