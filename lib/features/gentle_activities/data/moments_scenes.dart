import 'dart:math';

import 'package:golden_moments/features/gentle_activities/data/board_pictures.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

part 'moments_scenes.g.dart';

/// Where the scene pictures are bundled (one flat folder).
const _sceneAssets = 'assets/images/scenes';

/// How a scene would be opened once ads and the full set exist (board 54,
/// `TRANH_PHAN_LOAI.md`): two of each in every theme. Only data for now:
/// every scene is open and nothing reads the tier to lock or order one.
enum MomentsSceneTier { free, ad, fullSet }

const _adScenes = {
  'garden-allotment',
  'garden-orchard',
  'kitchen-cabin',
  'kitchen-sunroom',
  'seaside-cliff',
  'seaside-island',
  'music-cafe',
  'music-square',
  'animals-woodland',
  'animals-meadow',
  'travel-airfield',
  'travel-pass',
  'home-bedroom',
  'home-sewing',
  'work-post',
  'work-tailor',
};

const _fullSetScenes = {
  'garden-pond',
  'garden-mountain',
  'kitchen-fifties',
  'kitchen-seaside',
  'seaside-pier',
  'seaside-bay',
  'music-bandstand',
  'music-hall',
  'animals-pond',
  'animals-safari',
  'travel-station',
  'travel-ferry',
  'home-laundry',
  'home-porch',
  'work-carpenter',
  'work-farm',
};

/// The light a scene is painted in; it words the title at the end of the scene.
enum MomentsSceneTime { morning, noon, afternoon, evening }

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
    required this.time,
    required this.endTitle,
    required this.round1,
    required this.round2,
    required this.ready,
  });

  /// Stable id; also names its pictures and keys its saved boards.
  final String id;

  /// The [MomentsTheme.id] it belongs to.
  final String themeId;
  final String Function(AppLocalizations) name;
  final MomentsSceneTime time;

  /// One whole sentence for this scene's time of day and theme ("A lovely
  /// morning in the garden."), never built from parts.
  final String Function(AppLocalizations) endTitle;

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

  MomentsSceneTier get tier => _fullSetScenes.contains(id)
      ? MomentsSceneTier.fullSet
      : _adScenes.contains(id)
      ? MomentsSceneTier.ad
      : MomentsSceneTier.free;

  /// One line on what moves and sounds in a full set scene ("Ripples and a
  /// dragonfly"); null for the others.
  String? motionLine(AppLocalizations l10n) => switch (id) {
    'garden-pond' => l10n.momentsSceneMotionGardenPond,
    'garden-mountain' => l10n.momentsSceneMotionGardenMountain,
    'kitchen-fifties' => l10n.momentsSceneMotionKitchenFifties,
    'kitchen-seaside' => l10n.momentsSceneMotionKitchenSeaside,
    'seaside-pier' => l10n.momentsSceneMotionSeasidePier,
    'seaside-bay' => l10n.momentsSceneMotionSeasideBay,
    'music-bandstand' => l10n.momentsSceneMotionMusicBandstand,
    'music-hall' => l10n.momentsSceneMotionMusicHall,
    'animals-pond' => l10n.momentsSceneMotionAnimalsPond,
    'animals-safari' => l10n.momentsSceneMotionAnimalsSafari,
    'travel-station' => l10n.momentsSceneMotionTravelStation,
    'travel-ferry' => l10n.momentsSceneMotionTravelFerry,
    'home-laundry' => l10n.momentsSceneMotionHomeLaundry,
    'home-porch' => l10n.momentsSceneMotionHomePorch,
    'work-carpenter' => l10n.momentsSceneMotionWorkCarpenter,
    'work-farm' => l10n.momentsSceneMotionWorkFarm,
    _ => null,
  };

  /// A scene with sound and movement (the full set tier): the scene list
  /// shows it as a foil card and every screen of its play shows the foil
  /// (Tuấn, 2026-12-13: marked by tier, ahead of the sound and movement
  /// itself, which must land before release).
  bool get soundAndMovement => tier == MomentsSceneTier.fullSet;
}

/// The scene Start plays: a random one that is [MomentsScene.ready], from the
/// themes in [interests] when any of them has a scene, otherwise from all.
/// It avoids [lastSceneId] whenever another scene is left to pick. The app
/// passes `momentsUsableScenes`, so a hidden scene is never picked. The
/// scenes in [avoid] (the day's Daily moment) are picked only when no other
/// is left.
MomentsScene pickMomentsScene({
  required List<String> interests,
  String? lastSceneId,
  Random? random,
  List<MomentsScene> scenes = momentsScenes,
  Set<String> avoid = const {},
}) {
  var ready = [
    for (final scene in scenes)
      if (scene.ready) scene,
  ];
  if (ready.isEmpty) return scenes.first;
  final free = [
    for (final scene in ready)
      if (!avoid.contains(scene.id)) scene,
  ];
  if (free.isNotEmpty) ready = free;
  final liked = [
    for (final scene in ready)
      if (interests.contains(scene.themeId)) scene,
  ];
  var pool = liked.isEmpty ? ready : liked;
  final others = [
    for (final scene in pool)
      if (scene.id != lastSceneId) scene,
  ];
  if (others.isNotEmpty) pool = others;
  return pool[(random ?? Random()).nextInt(pool.length)];
}

/// Which [count] of a round's three things are on the board: all three, or a
/// random 2 (kept in the scene's own order). The same [seed] always gives the
/// same things, so a round keeps them when it is rebuilt or carried on.
List<ActivityPicture> momentsRoundThings(
  MomentsScene scene,
  int round,
  int count,
  int seed,
) {
  final all = scene.pictures(round);
  if (count >= all.length) return all;
  final order = [for (var i = 0; i < all.length; i++) i]
    ..shuffle(Random(seed * 7 + round));
  final keep = order.take(count).toList()..sort();
  return [for (final i in keep) all[i]];
}

/// The pictures of a round's board of [pairs] pairs. Up to three pairs are the
/// round's own things ([momentsRoundThings]). A larger board keeps all three
/// and adds single painted things from the other scenes of the same theme
/// ([scenes]; those that are [hidden] by the carer give none), so it stays in
/// one style and never shows a whole scene. Only when these run out does it
/// take the scene's own other three. The same [seed] gives the same board,
/// and the two rounds add different things while there are enough.
List<ActivityPicture> momentsRoundPictures(
  MomentsScene scene,
  int round,
  int pairs,
  int seed, {
  bool Function(MomentsScene)? hidden,
  List<MomentsScene> scenes = momentsScenes,
}) {
  final own = momentsRoundThings(scene, round, pairs, seed);
  if (pairs <= own.length) return own;
  final others = [
    for (final other in scenes)
      if (other.themeId == scene.themeId && other.id != scene.id && other.ready)
        other,
  ];
  // Shuffled before the hidden ones are left out, so hiding a scene changes
  // as little of a board as it can.
  final pool = [
    for (final other in others)
      for (final r in const [1, 2])
        for (final picture in other.pictures(r)) (other, picture),
  ]..shuffle(Random(seed * 7));
  final ownIds = {...scene.round1, ...scene.round2};
  final free = [
    for (final (other, picture) in pool)
      if (!(hidden?.call(other) ?? false) && !ownIds.contains(picture.id))
        picture,
  ];
  final add = pairs - own.length;
  final first = momentsDifferentPictures(free, add, chosen: scene.pictures(1));
  final firstIds = {for (final p in first) p.id};
  final from = round == 1
      ? free
      : [
          ...free.where((p) => !firstIds.contains(p.id)),
          ...free.where((p) => firstIds.contains(p.id)),
        ];
  return [
    ...own,
    ...momentsDifferentPictures(
      [...from, ...scene.pictures(round == 1 ? 2 : 1)],
      add,
      chosen: own,
    ),
  ];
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
