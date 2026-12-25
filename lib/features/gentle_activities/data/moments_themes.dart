import 'package:golden_moments/features/gentle_activities/data/moments_photo_style.dart';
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
    required this.shortName,
    required this.ideas,
    required this.scene,
    required this.pictureIds,
  });

  /// Stable id; also keys the saved Picture pairs board of this theme.
  final String id;
  final String Function(AppLocalizations) name;

  /// A short lower-case name for inside a sentence ("the garden pictures").
  final String Function(AppLocalizations) shortName;

  /// Two or three open questions about the theme, for Picture pairs and Look
  /// together, each written as `Ask: “…”`. Never a recall question.
  final List<String Function(AppLocalizations)> ideas;
  final AssetImage scene;

  /// The simple drawings of the theme. Every drawing of the library is in at
  /// least one theme. The first one stands for the set in the scene list.
  final List<String> pictureIds;

  /// The theme's drawings, in order, from the bundled library.
  List<ActivityPicture> get pictures => [
    for (final id in pictureIds)
      for (final picture in ActivityPicture.samples)
        if (picture.id == id) picture,
  ];

  /// The theme's photo-style pictures; empty for a theme that has none.
  List<ActivityPicture> get photoStylePictures =>
      momentsPhotoStylePictures[id] ?? const [];
}

/// The eight themes in the order the picker shows them, four at a time.
const momentsThemes = <MomentsTheme>[
  MomentsTheme(
    id: 'garden',
    name: _garden,
    shortName: _shortGarden,
    ideas: [_ideaGarden1, _ideaGarden2, _ideaGarden3],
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
      'vase-of-flowers',
      'autumn-leaf',
      'acorn',
      'mushroom',
      'cactus',
      'pine-tree',
      'palm-tree',
      'snail',
      'frog',
      'bird',
      'pumpkin',
      'wellington-boots',
      'straw-hat',
      'haystack',
      'windmill',
      'rainbow',
      'sun',
      'rain-cloud',
      'barn',
    ],
  ),
  MomentsTheme(
    id: 'kitchen',
    name: _kitchen,
    shortName: _shortKitchen,
    ideas: [_ideaKitchen1, _ideaKitchen2, _ideaKitchen3],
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
      'cake',
      'cupcake',
      'apple-pie',
      'biscuits',
      'bread-roll',
      'sandwich',
      'soup-bowl',
      'coffee-cup',
      'milk-jug',
      'honey-jar',
      'cheese',
      'boiled-egg',
      'chocolate-bar',
      'ice-cream',
      'lemonade',
      'apple',
      'pear',
      'strawberry',
      'banana',
      'lemon',
      'cherries',
      'orange',
      'peach',
      'plum',
      'grapes',
      'pineapple',
      'watermelon',
      'mango',
      'kiwi',
      'coconut',
      'blueberries',
      'pomegranate',
      'carrot',
      'tomato',
      'potato',
      'onion',
      'broccoli',
      'corn-cob',
    ],
  ),
  MomentsTheme(
    id: 'seaside',
    name: _seaside,
    shortName: _shortSeaside,
    ideas: [_ideaSeaside1, _ideaSeaside2, _ideaSeaside3],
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
      'fishing-rod',
      'fish',
      'turtle',
      'palm-tree',
      'kite',
      'ice-cream',
      'sunrise',
      'coconut',
      'swan',
      'moon',
      'penguin',
    ],
  ),
  MomentsTheme(
    id: 'music',
    name: _music,
    shortName: _shortMusic,
    ideas: [_ideaMusic1, _ideaMusic2, _ideaMusic3],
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
    shortName: _shortAnimals,
    ideas: [_ideaAnimals1, _ideaAnimals2, _ideaAnimals3],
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
      'bird',
      'fish',
      'frog',
      'owl',
      'goose',
      'swan',
      'parrot',
      'penguin',
      'deer',
      'fox',
      'lion',
      'elephant',
      'giraffe',
      'turtle',
      'snail',
      'butterfly',
      'bee',
      'ladybird',
    ],
  ),
  MomentsTheme(
    id: 'travel',
    name: _travel,
    shortName: _shortTravel,
    ideas: [_ideaTravel1, _ideaTravel2, _ideaTravel3],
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
      'mountain',
      'waterfall',
      'stone-bridge',
      'campfire',
      'camera',
      'balloon',
      'handbag',
      'umbrella',
      'snowflake',
      'snowman',
      'moon',
      'windmill',
    ],
  ),
  MomentsTheme(
    id: 'homelife',
    name: _homeLife,
    shortName: _shortHome,
    ideas: [_ideaHome1, _ideaHome2, _ideaHome3],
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
      'house',
      'key',
      'umbrella',
      'glasses',
      'teddy-bear',
      'playing-cards',
      'chess',
      'football',
      'pocket-watch',
      'scarf',
      'woolly-hat',
      'handbag',
      'vase-of-flowers',
      'radio',
      'telephone',
      'typewriter',
    ],
  ),
  MomentsTheme(
    id: 'work',
    name: _work,
    shortName: _shortWork,
    ideas: [_ideaWork1, _ideaWork2, _ideaWork3],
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
      'barn',
      'haystack',
      'windmill',
      'camera',
      'books',
      'fishing-rod',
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

String _shortGarden(AppLocalizations l10n) => l10n.momentsThemeShortGarden;
String _ideaGarden1(AppLocalizations l10n) => l10n.momentsIdeaThemeGarden1;
String _ideaGarden2(AppLocalizations l10n) => l10n.momentsIdeaThemeGarden2;
String _ideaGarden3(AppLocalizations l10n) => l10n.momentsIdeaThemeGarden3;
String _shortKitchen(AppLocalizations l10n) => l10n.momentsThemeShortKitchen;
String _ideaKitchen1(AppLocalizations l10n) => l10n.momentsIdeaThemeKitchen1;
String _ideaKitchen2(AppLocalizations l10n) => l10n.momentsIdeaThemeKitchen2;
String _ideaKitchen3(AppLocalizations l10n) => l10n.momentsIdeaThemeKitchen3;
String _shortSeaside(AppLocalizations l10n) => l10n.momentsThemeShortSeaside;
String _ideaSeaside1(AppLocalizations l10n) => l10n.momentsIdeaThemeSeaside1;
String _ideaSeaside2(AppLocalizations l10n) => l10n.momentsIdeaThemeSeaside2;
String _ideaSeaside3(AppLocalizations l10n) => l10n.momentsIdeaThemeSeaside3;
String _shortMusic(AppLocalizations l10n) => l10n.momentsThemeShortMusic;
String _ideaMusic1(AppLocalizations l10n) => l10n.momentsIdeaThemeMusic1;
String _ideaMusic2(AppLocalizations l10n) => l10n.momentsIdeaThemeMusic2;
String _ideaMusic3(AppLocalizations l10n) => l10n.momentsIdeaThemeMusic3;
String _shortAnimals(AppLocalizations l10n) => l10n.momentsThemeShortAnimals;
String _ideaAnimals1(AppLocalizations l10n) => l10n.momentsIdeaThemeAnimals1;
String _ideaAnimals2(AppLocalizations l10n) => l10n.momentsIdeaThemeAnimals2;
String _ideaAnimals3(AppLocalizations l10n) => l10n.momentsIdeaThemeAnimals3;
String _shortTravel(AppLocalizations l10n) => l10n.momentsThemeShortTravel;
String _ideaTravel1(AppLocalizations l10n) => l10n.momentsIdeaThemeTravel1;
String _ideaTravel2(AppLocalizations l10n) => l10n.momentsIdeaThemeTravel2;
String _ideaTravel3(AppLocalizations l10n) => l10n.momentsIdeaThemeTravel3;
String _shortHome(AppLocalizations l10n) => l10n.momentsThemeShortHome;
String _ideaHome1(AppLocalizations l10n) => l10n.momentsIdeaThemeHome1;
String _ideaHome2(AppLocalizations l10n) => l10n.momentsIdeaThemeHome2;
String _ideaHome3(AppLocalizations l10n) => l10n.momentsIdeaThemeHome3;
String _shortWork(AppLocalizations l10n) => l10n.momentsThemeShortWork;
String _ideaWork1(AppLocalizations l10n) => l10n.momentsIdeaThemeWork1;
String _ideaWork2(AppLocalizations l10n) => l10n.momentsIdeaThemeWork2;
String _ideaWork3(AppLocalizations l10n) => l10n.momentsIdeaThemeWork3;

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
