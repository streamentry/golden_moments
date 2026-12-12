import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// A theme of bundled drawings for Picture pairs and Look together in the
/// Moments redesign (`GM_REDESIGN`): a name, a scene picture for its card
/// and the ids of its drawings in the picture library.
class MomentsTheme {
  const new({
    required this.id,
    required this.name,
    required this.scene,
    required this.pictureIds,
  });

  /// Stable id; also keys the saved Picture pairs board of this theme.
  final String id;
  final String Function(AppLocalizations) name;
  final AssetImage scene;
  final List<String> pictureIds;

  /// The theme's drawings, in order, from the bundled library.
  List<ActivityPicture> get pictures => [
    for (final id in pictureIds)
      for (final picture in ActivityPicture.samples)
        if (picture.id == id) picture,
  ];
}

/// The eight themes in the order the picker shows them, four at a time.
const momentsThemes = <MomentsTheme>[
  MomentsTheme(
    id: 'garden',
    name: _garden,
    scene: AssetImage('assets/images/moments/scene_home.jpg'),
    pictureIds: [
      'sunflower',
      'tulip',
      'rose',
      'daisies',
      'watering-can',
      'potted-plant',
      'tree',
      'wheelbarrow',
      'birdhouse',
      'butterfly',
      'bee',
      'ladybird',
    ],
  ),
  MomentsTheme(
    id: 'kitchen',
    name: _kitchen,
    scene: AssetImage('assets/images/moments/scene_kitchen.jpg'),
    pictureIds: [
      'teacup',
      'kettle',
      'teapot',
      'coffee-pot',
      'frying-pan',
      'cooking-pot',
      'mixing-bowl',
      'rolling-pin',
      'wooden-spoon',
      'toaster',
      'jam-jar',
      'bread',
    ],
  ),
  MomentsTheme(
    id: 'seaside',
    name: _seaside,
    scene: AssetImage('assets/images/moments/scene_seaside.jpg'),
    pictureIds: [
      'sailboat',
      'rowing-boat',
      'steamship',
      'lighthouse',
      'anchor',
      'beach-umbrella',
      'seashell',
      'starfish',
      'crab',
      'seahorse',
      'dolphin',
      'sun',
    ],
  ),
  MomentsTheme(
    id: 'music',
    name: _music,
    scene: AssetImage('assets/images/moments/scene_music.jpg'),
    pictureIds: [
      'guitar',
      'piano',
      'violin',
      'accordion',
      'harmonica',
      'trumpet',
      'drum',
      'record-player',
      'radio',
    ],
  ),
  MomentsTheme(
    id: 'animals',
    name: _animals,
    scene: AssetImage('assets/images/moments/scene_animals.jpg'),
    pictureIds: [
      'dog',
      'cat',
      'rabbit',
      'duck',
      'hen',
      'sheep',
      'horse',
      'cow',
      'pig',
      'goat',
      'squirrel',
      'hedgehog',
    ],
  ),
  MomentsTheme(
    id: 'travel',
    name: _travel,
    scene: AssetImage('assets/images/moments/scene_travel.jpg'),
    pictureIds: [
      'car',
      'bicycle',
      'train',
      'bus',
      'airplane',
      'helicopter',
      'scooter',
      'tractor',
      'suitcase',
      'signpost',
      'compass',
      'globe',
    ],
  ),
  MomentsTheme(
    id: 'homelife',
    name: _homeLife,
    scene: AssetImage('assets/images/moments/scene_homelife.jpg'),
    pictureIds: [
      'armchair',
      'rocking-chair',
      'lamp',
      'clock',
      'books',
      'bookshelf',
      'candle',
      'fireplace',
      'bed',
      'window-curtains',
      'front-door',
      'letterbox',
    ],
  ),
  MomentsTheme(
    id: 'work',
    name: _work,
    scene: AssetImage('assets/images/moments/scene_work.jpg'),
    pictureIds: [
      'sewing-machine',
      'typewriter',
      'flat-iron',
      'broom',
      'bucket',
      'knitting',
      'ball-of-wool',
      'button-tin',
      'paint-palette',
      'telephone',
      'wheelbarrow',
      'tractor',
    ],
  ),
];

String _garden(AppLocalizations l10n) => l10n.momentsThemeGarden;
String _kitchen(AppLocalizations l10n) => l10n.momentsThemeKitchen;
String _seaside(AppLocalizations l10n) => l10n.momentsThemeSeaside;
String _music(AppLocalizations l10n) => l10n.momentsThemeMusic;
String _animals(AppLocalizations l10n) => l10n.momentsThemeAnimals;
String _travel(AppLocalizations l10n) => l10n.momentsThemeTravel;
String _homeLife(AppLocalizations l10n) => l10n.momentsThemeHomeLife;
String _work(AppLocalizations l10n) => l10n.momentsThemeWork;

/// [themes] with the ones whose id is in [interests] first; within each part
/// the usual order is kept. With no interests the list is returned as it is.
List<MomentsTheme> momentsThemesInterestsFirst(
  List<MomentsTheme> themes,
  List<String> interests,
) {
  if (interests.isEmpty) return themes;
  return [
    ...themes.where((t) => interests.contains(t.id)),
    ...themes.where((t) => !interests.contains(t.id)),
  ];
}
