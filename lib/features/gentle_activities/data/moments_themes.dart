import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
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
    this.boardIdeas,
    this.interestId,
    this.oldDaysCover = MomentsOldDaysRegion.europe,
  });

  /// Stable id; also keys the saved Picture pairs board of this theme.
  final String id;
  final String Function(AppLocalizations) name;

  /// A short lower-case name for inside a sentence ("the garden pictures").
  final String Function(AppLocalizations) shortName;

  /// Two or three open questions about the theme, for Picture pairs and Look
  /// together, each written as `Ask: “…”`. Never a recall question.
  final List<String Function(AppLocalizations)> ideas;

  /// The questions for its simple and photo-style pictures where [ideas] fit
  /// its painted scenes only: Places has mountains, its scenes are of the sea.
  final List<String Function(AppLocalizations)>? boardIdeas;
  final AssetImage scene;

  /// The simple drawings of the theme. Every drawing of the library is in at
  /// least one theme. The first one stands for the set in the scene list.
  final List<String> pictureIds;

  /// The theme of this id counts as enjoyed when it is among their interests;
  /// the theme's own [id] when null.
  final String? interestId;

  /// Whether the theme is among [interests].
  bool enjoyedBy(List<String> interests) =>
      interests.contains(interestId ?? id);

  /// The region whose first picture is on the card while The old days shows a
  /// mix, so the card stays the same from one game to the next.
  final MomentsOldDaysRegion oldDaysCover;

  /// The pictures of The old days, by region; null for the other themes. A
  /// theme has these or the other styles, never both.
  Map<MomentsOldDaysRegion, List<ActivityPicture>>? get oldDaysPictures =>
      id == 'old-days' ? momentsOldDaysAll : momentsOldDaysPictures[id];

  /// What to ask about a simple or photo-style picture of the theme.
  List<String Function(AppLocalizations)> get pictureIdeas =>
      boardIdeas ?? ideas;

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

/// The eight themes in the order the choosers show them, four at a time. The
/// ids are older than some of the names and stay as they are: saved boards,
/// interests and scenes name themes by them ("garden" is Flowers, "kitchen" is
/// Food and "seaside" is Places).
const momentsThemes = <MomentsTheme>[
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
      'steamship',
      'balloon',
      'suitcase',
      'signpost',
      'compass',
      'globe',
      'camera',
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
      'pumpkin',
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
      'vase-of-flowers',
      'potted-plant',
      'cactus',
      'watering-can',
      'wheelbarrow',
      'birdhouse',
      'butterfly',
      'bee',
      'ladybird',
      'snail',
      'wellington-boots',
      'straw-hat',
    ],
  ),
  MomentsTheme(
    id: 'seaside',
    name: _seaside,
    shortName: _shortSeaside,
    ideas: [_ideaSeaside1, _ideaSeaside2, _ideaSeaside3],
    boardIdeas: [_ideaTravel3, _ideaLike, _ideaTravel1],
    scene: AssetImage('assets/images/moments/scene_seaside.jpg'),
    pictureIds: [
      'mountain',
      'lighthouse',
      'sailboat',
      'waterfall',
      'stone-bridge',
      'beach-umbrella',
      'palm-tree',
      'windmill',
      'sunrise',
      'rainbow',
      'tree',
      'pine-tree',
      'campfire',
      'rowing-boat',
      'steamship',
      'anchor',
      'seashell',
      'starfish',
      'crab',
      'seahorse',
      'dolphin',
      'fishing-rod',
      'kite',
      'autumn-leaf',
      'acorn',
      'mushroom',
      'sun',
      'moon',
      'rain-cloud',
      'snowflake',
      'snowman',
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

/// The four themes of The old days, in the order they are shown. They have
/// pictures of that style only.
const momentsOldDaysThemes = <MomentsTheme>[
  MomentsTheme(
    id: 'old-days-home',
    name: _oldHome,
    shortName: _shortHome,
    ideas: [_ideaOldHome, _ideaLike, _ideaCatchesEye],
    scene: AssetImage('assets/images/moments/scene_homelife.jpg'),
    pictureIds: [],
    interestId: 'homelife',
    oldDaysCover: MomentsOldDaysRegion.asia,
  ),
  MomentsTheme(
    id: 'old-days-travel',
    name: _travel,
    shortName: _shortTravel,
    ideas: [_ideaOldTravel, _ideaTravel3, _ideaLike],
    scene: AssetImage('assets/images/moments/scene_travel.jpg'),
    pictureIds: [],
    interestId: 'travel',
  ),
  MomentsTheme(
    id: 'old-days-streets',
    name: _oldStreets,
    shortName: _shortOldStreets,
    ideas: [_ideaOldStreets1, _ideaOldStreets2, _ideaOldStreets3],
    scene: AssetImage('assets/images/scenes/travel-city_full.webp'),
    pictureIds: [],
    oldDaysCover: MomentsOldDaysRegion.asia,
  ),
  MomentsTheme(
    id: 'old-days-music',
    name: _music,
    shortName: _shortMusic,
    ideas: [_ideaOldMusic, _ideaLike, _ideaCatchesEye],
    scene: AssetImage('assets/images/moments/scene_music.jpg'),
    pictureIds: [],
    interestId: 'music',
  ),
];

/// The old days as one card of Look together: things of all its themes.
const momentsOldDaysTogether = MomentsTheme(
  id: 'old-days',
  name: _oldDays,
  shortName: _shortOldDays,
  ideas: [_ideaOldHome, _ideaLike, _ideaCatchesEye],
  scene: AssetImage('assets/images/moments/scene_homelife.jpg'),
  pictureIds: [],
);

String _oldDays(AppLocalizations l10n) => l10n.momentsStyleOldDays;
String _shortOldDays(AppLocalizations l10n) => l10n.momentsThemeShortOldDays;
String _ideaLike(AppLocalizations l10n) => l10n.momentsIdeaLike;
String _ideaCatchesEye(AppLocalizations l10n) => l10n.momentsIdeaCatchesEye;
String _oldHome(AppLocalizations l10n) => l10n.momentsThemeOldHome;
String _oldStreets(AppLocalizations l10n) => l10n.momentsThemeOldStreets;
String _shortOldStreets(AppLocalizations l10n) =>
    l10n.momentsThemeShortOldStreets;
String _ideaOldHome(AppLocalizations l10n) => l10n.momentsIdeaOldHome;
String _ideaOldTravel(AppLocalizations l10n) => l10n.momentsIdeaOldTravel;
String _ideaOldStreets1(AppLocalizations l10n) => l10n.momentsIdeaOldStreets1;
String _ideaOldStreets2(AppLocalizations l10n) => l10n.momentsIdeaOldStreets2;
String _ideaOldStreets3(AppLocalizations l10n) => l10n.momentsIdeaOldStreets3;
String _ideaOldMusic(AppLocalizations l10n) => l10n.momentsIdeaOldMusic;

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
