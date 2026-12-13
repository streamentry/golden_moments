import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

part 'moments_scenes.g.dart';

/// Where the scene pictures are bundled (one flat folder).
const _sceneAssets = 'assets/images/scenes';

/// One painted scene of the Moments scene list (`GM_REDESIGN`): a whole
/// picture, two close-ups of its corners and the six things in it. Three
/// things sit in the scene's left half (round 1, the first corner) and three
/// in the right half (round 2, the second corner).
///
/// A scene that is not [ready] has no pictures in the app yet: the list
/// shows it as "Coming soon" and it cannot be opened.
class MomentsScene {
  const new({
    required this.id,
    required this.themeId,
    required this.name,
    required this.round1,
    required this.round2,
    required this.ready,
  });

  /// Stable id; also names its pictures and keys its saved boards.
  final String id;

  /// The [MomentsTheme.id] it belongs to.
  final String themeId;
  final String Function(AppLocalizations) name;

  /// Library-style ids of the three things of each round.
  final List<String> round1;
  final List<String> round2;
  final bool ready;

  AssetImage get full => AssetImage('$_sceneAssets/${id}_full.webp');
  AssetImage get corner1 => AssetImage('$_sceneAssets/${id}_corner1.webp');
  AssetImage get corner2 => AssetImage('$_sceneAssets/${id}_corner2.webp');

  /// The things of round 1 or 2, drawn from this scene.
  List<ActivityPicture> pictures(int round) => [
    for (final thing in round == 1 ? round1 : round2)
      ActivityPicture(
        // The library id, so a thing the library knows takes its shared,
        // translated name; a new one falls back to [label].
        id: thing,
        label: _englishName(thing),
        asset: '$_sceneAssets/${id}_tile_$thing.webp',
      ),
  ];

  MomentsTheme get theme => momentsThemes.firstWhere((t) => t.id == themeId);
}

/// "garden-bench" → "Garden bench".
String _englishName(String id) {
  final words = id.replaceAll('-', ' ');
  return words[0].toUpperCase() + words.substring(1);
}

/// Every scene, in catalogue order: six for each theme.
const List<MomentsScene> momentsScenes = _scenes;

/// The scenes of [theme], in catalogue order.
List<MomentsScene> momentsScenesOf(MomentsTheme theme) => [
  for (final scene in momentsScenes)
    if (scene.themeId == theme.id) scene,
];

/// Two or three names in a sentence ("Rose, wheelbarrow and butterfly").
/// Names after the first start in lower case, except in languages that
/// write nouns with a capital.
String momentsThingsList(AppLocalizations l10n, List<ActivityPicture> things) {
  final names = [for (final t in things) t.localizedLabel(l10n)];
  final capitalNouns = const {
    'de',
    'lb',
  }.contains(l10n.localeName.split('_').first);
  String later(String name) => capitalNouns || name.isEmpty
      ? name
      : name[0].toLowerCase() + name.substring(1);
  return switch (names.length) {
    1 => names[0],
    2 => l10n.momentsListOfTwo(names[0], later(names[1])),
    _ => l10n.momentsListOfThree(names[0], later(names[1]), later(names[2])),
  };
}
