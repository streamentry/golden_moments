import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/l10n/l10n.dart';

/// Pictures that look like photographs, by theme id. They are
/// AI-generated, not photographs (`docs/photo-style-image-sources.json`), so
/// no text calls them real photos. The first one stands for the set on the
/// theme's card. Themes that are not here have none.
const momentsPhotoStylePictures = <String, List<ActivityPicture>>{
  'animals': [
    ActivityPicture(
      id: 'farm-cow',
      label: 'Cow',
      asset: 'assets/images/photo_style/farm-cow.webp',
    ),
    ActivityPicture(
      id: 'farm-rabbit',
      label: 'Rabbit',
      asset: 'assets/images/photo_style/farm-rabbit.webp',
    ),
    ActivityPicture(
      id: 'farm-buffalo',
      label: 'Water buffalo',
      asset: 'assets/images/photo_style/farm-buffalo.webp',
    ),
    ActivityPicture(
      id: 'farm-duck',
      label: 'Duck with ducklings',
      asset: 'assets/images/photo_style/farm-duck.webp',
    ),
    ActivityPicture(
      id: 'farm-goat',
      label: 'Goat',
      asset: 'assets/images/photo_style/farm-goat.webp',
    ),
    ActivityPicture(
      id: 'farm-horse',
      label: 'Horse',
      asset: 'assets/images/photo_style/farm-horse.webp',
    ),
    ActivityPicture(
      id: 'farm-pig',
      label: 'Pig',
      asset: 'assets/images/photo_style/farm-pig.webp',
    ),
    ActivityPicture(
      id: 'farm-rooster',
      label: 'Rooster',
      asset: 'assets/images/photo_style/farm-rooster.webp',
    ),
    ActivityPicture(
      id: 'safari-cheetah',
      label: 'Cheetah',
      asset: 'assets/images/photo_style/safari-cheetah.webp',
    ),
    ActivityPicture(
      id: 'safari-crocodile',
      label: 'Crocodile',
      asset: 'assets/images/photo_style/safari-crocodile.webp',
    ),
    ActivityPicture(
      id: 'safari-elephant',
      label: 'Elephant',
      asset: 'assets/images/photo_style/safari-elephant.webp',
    ),
    ActivityPicture(
      id: 'safari-fox',
      label: 'Fox',
      asset: 'assets/images/photo_style/safari-fox.webp',
    ),
    ActivityPicture(
      id: 'safari-jaguar',
      label: 'Jaguar',
      asset: 'assets/images/photo_style/safari-jaguar.webp',
    ),
    ActivityPicture(
      id: 'safari-lion',
      label: 'Lion',
      asset: 'assets/images/photo_style/safari-lion.webp',
    ),
    ActivityPicture(
      id: 'safari-macaw',
      label: 'Parrot',
      asset: 'assets/images/photo_style/safari-macaw.webp',
    ),
    ActivityPicture(
      id: 'safari-peacock',
      label: 'Peacock',
      asset: 'assets/images/photo_style/safari-peacock.webp',
    ),
    ActivityPicture(
      id: 'safari-polar-bear',
      label: 'Polar bear',
      asset: 'assets/images/photo_style/safari-polar-bear.webp',
    ),
    ActivityPicture(
      id: 'safari-raccoon',
      label: 'Raccoon',
      asset: 'assets/images/photo_style/safari-raccoon.webp',
    ),
    ActivityPicture(
      id: 'safari-rhino',
      label: 'Rhinoceros',
      asset: 'assets/images/photo_style/safari-rhino.webp',
    ),
    ActivityPicture(
      id: 'safari-squirrel',
      label: 'Squirrel',
      asset: 'assets/images/photo_style/safari-squirrel.webp',
    ),
    ActivityPicture(
      id: 'safari-tiger',
      label: 'Tiger',
      asset: 'assets/images/photo_style/safari-tiger.webp',
    ),
    ActivityPicture(
      id: 'safari-turtle',
      label: 'Sea turtle',
      asset: 'assets/images/photo_style/safari-turtle.webp',
    ),
    ActivityPicture(
      id: 'safari-wolf',
      label: 'Wolf',
      asset: 'assets/images/photo_style/safari-wolf.webp',
    ),
    ActivityPicture(
      id: 'safari-zebra',
      label: 'Zebra',
      asset: 'assets/images/photo_style/safari-zebra.webp',
    ),
  ],
  'travel': [
    ActivityPicture(
      id: 'car-red-small',
      label: 'Red car',
      asset: 'assets/images/photo_style/car-red-small.webp',
    ),
    ActivityPicture(
      id: 'car-1960s',
      label: 'Green and cream car',
      asset: 'assets/images/photo_style/car-1960s.webp',
    ),
    ActivityPicture(
      id: 'car-black',
      label: 'Black car',
      asset: 'assets/images/photo_style/car-black.webp',
    ),
    ActivityPicture(
      id: 'car-blue-estate',
      label: 'Dark blue station wagon',
      asset: 'assets/images/photo_style/car-blue-estate.webp',
    ),
    ActivityPicture(
      id: 'car-blue-open',
      label: 'Light blue convertible',
      asset: 'assets/images/photo_style/car-blue-open.webp',
    ),
    ActivityPicture(
      id: 'car-green-pickup',
      label: 'Green pickup truck',
      asset: 'assets/images/photo_style/car-green-pickup.webp',
    ),
    ActivityPicture(
      id: 'car-orange',
      label: 'Orange car',
      asset: 'assets/images/photo_style/car-orange.webp',
    ),
    ActivityPicture(
      id: 'car-striped',
      label: 'Sports car with stripes',
      asset: 'assets/images/photo_style/car-striped.webp',
    ),
    ActivityPicture(
      id: 'car-white-suv',
      label: 'White car',
      asset: 'assets/images/photo_style/car-white-suv.webp',
    ),
    ActivityPicture(
      id: 'car-yellow',
      label: 'Yellow car',
      asset: 'assets/images/photo_style/car-yellow.webp',
    ),
  ],
  'kitchen': [
    ActivityPicture(
      id: 'dessert-pancakes',
      label: 'Pancakes',
      asset: 'assets/images/photo_style/dessert-pancakes.webp',
    ),
    ActivityPicture(
      id: 'dessert-caramel-cake',
      label: 'Caramel cake',
      asset: 'assets/images/photo_style/dessert-caramel-cake.webp',
    ),
    ActivityPicture(
      id: 'dessert-crepe',
      label: 'Crepes with strawberries',
      asset: 'assets/images/photo_style/dessert-crepe.webp',
    ),
    ActivityPicture(
      id: 'dessert-macarons',
      label: 'Macarons',
      asset: 'assets/images/photo_style/dessert-macarons.webp',
    ),
    ActivityPicture(
      id: 'dessert-pastries',
      label: 'Fruit tarts',
      asset: 'assets/images/photo_style/dessert-pastries.webp',
    ),
    ActivityPicture(
      id: 'dessert-sundae',
      label: 'Ice cream sundae',
      asset: 'assets/images/photo_style/dessert-sundae.webp',
    ),
    ActivityPicture(
      id: 'street-bao',
      label: 'Steamed buns',
      asset: 'assets/images/photo_style/street-bao.webp',
    ),
    ActivityPicture(
      id: 'street-burger',
      label: 'Hamburger',
      asset: 'assets/images/photo_style/street-burger.webp',
    ),
    ActivityPicture(
      id: 'street-dumplings',
      label: 'Steamed dumplings',
      asset: 'assets/images/photo_style/street-dumplings.webp',
    ),
    ActivityPicture(
      id: 'street-pancake-roll',
      label: 'Banana crepe',
      asset: 'assets/images/photo_style/street-pancake-roll.webp',
    ),
    ActivityPicture(
      id: 'street-pizza',
      label: 'Slice of pizza',
      asset: 'assets/images/photo_style/street-pizza.webp',
    ),
    ActivityPicture(
      id: 'street-ramen',
      label: 'Noodle soup',
      asset: 'assets/images/photo_style/street-ramen.webp',
    ),
    ActivityPicture(
      id: 'street-samosa',
      label: 'Samosas',
      asset: 'assets/images/photo_style/street-samosa.webp',
    ),
    ActivityPicture(
      id: 'street-satay',
      label: 'Chicken skewers',
      asset: 'assets/images/photo_style/street-satay.webp',
    ),
    ActivityPicture(
      id: 'street-taco',
      label: 'Tacos',
      asset: 'assets/images/photo_style/street-taco.webp',
    ),
    ActivityPicture(
      id: 'street-takoyaki',
      label: 'Takoyaki',
      asset: 'assets/images/photo_style/street-takoyaki.webp',
    ),
  ],
  'garden': [
    ActivityPicture(
      id: 'flower-hibiscus',
      label: 'Red hibiscus',
      asset: 'assets/images/photo_style/flower-hibiscus.webp',
    ),
    ActivityPicture(
      id: 'flower-rose',
      label: 'Pink rose',
      asset: 'assets/images/photo_style/flower-rose.webp',
    ),
    ActivityPicture(
      id: 'flower-anthurium',
      label: 'Red anthurium',
      asset: 'assets/images/photo_style/flower-anthurium.webp',
    ),
    ActivityPicture(
      id: 'flower-chrysanthemum',
      label: 'Orange chrysanthemum',
      asset: 'assets/images/photo_style/flower-chrysanthemum.webp',
    ),
    ActivityPicture(
      id: 'flower-delphinium',
      label: 'Purple delphinium',
      asset: 'assets/images/photo_style/flower-delphinium.webp',
    ),
    ActivityPicture(
      id: 'flower-frangipani',
      label: 'White frangipani',
      asset: 'assets/images/photo_style/flower-frangipani.webp',
    ),
    ActivityPicture(
      id: 'flower-hydrangea',
      label: 'Blue hydrangea',
      asset: 'assets/images/photo_style/flower-hydrangea.webp',
    ),
    ActivityPicture(
      id: 'flower-plumeria',
      label: 'Pink frangipani',
      asset: 'assets/images/photo_style/flower-plumeria.webp',
    ),
    ActivityPicture(
      id: 'flower-saraca',
      label: 'Orange ashoka flowers',
      asset: 'assets/images/photo_style/flower-saraca.webp',
    ),
    ActivityPicture(
      id: 'flower-sunflower',
      label: 'Sunflower',
      asset: 'assets/images/photo_style/flower-sunflower.webp',
    ),
  ],
  'seaside': [
    ActivityPicture(
      id: 'mountain-peak',
      label: 'Snowy mountain',
      asset: 'assets/images/photo_style/mountain-peak.webp',
    ),
    ActivityPicture(
      id: 'landscape-aurora',
      label: 'Northern lights',
      asset: 'assets/images/photo_style/landscape-aurora.webp',
    ),
    ActivityPicture(
      id: 'landscape-beach',
      label: 'Palm tree on a beach',
      asset: 'assets/images/photo_style/landscape-beach.webp',
    ),
    ActivityPicture(
      id: 'landscape-canyon',
      label: 'Canyon',
      asset: 'assets/images/photo_style/landscape-canyon.webp',
    ),
    ActivityPicture(
      id: 'landscape-cliff',
      label: 'White cliffs',
      asset: 'assets/images/photo_style/landscape-cliff.webp',
    ),
    ActivityPicture(
      id: 'landscape-coral',
      label: 'Coral reef',
      asset: 'assets/images/photo_style/landscape-coral.webp',
    ),
    ActivityPicture(
      id: 'landscape-desert',
      label: 'Sand dunes',
      asset: 'assets/images/photo_style/landscape-desert.webp',
    ),
    ActivityPicture(
      id: 'landscape-forest',
      label: 'Forest path',
      asset: 'assets/images/photo_style/landscape-forest.webp',
    ),
    ActivityPicture(
      id: 'landscape-iceberg',
      label: 'Iceberg',
      asset: 'assets/images/photo_style/landscape-iceberg.webp',
    ),
    ActivityPicture(
      id: 'landscape-lake',
      label: 'Lake with a dock',
      asset: 'assets/images/photo_style/landscape-lake.webp',
    ),
    ActivityPicture(
      id: 'landscape-rainforest',
      label: 'Rainforest',
      asset: 'assets/images/photo_style/landscape-rainforest.webp',
    ),
    ActivityPicture(
      id: 'landscape-range',
      label: 'Mountain range',
      asset: 'assets/images/photo_style/landscape-range.webp',
    ),
    ActivityPicture(
      id: 'landscape-river',
      label: 'River',
      asset: 'assets/images/photo_style/landscape-river.webp',
    ),
    ActivityPicture(
      id: 'landscape-savannah',
      label: 'Acacia tree',
      asset: 'assets/images/photo_style/landscape-savannah.webp',
    ),
    ActivityPicture(
      id: 'landscape-snow',
      label: 'Cabin in the snow',
      asset: 'assets/images/photo_style/landscape-snow.webp',
    ),
    ActivityPicture(
      id: 'landscape-sunset',
      label: 'Sunset over the sea',
      asset: 'assets/images/photo_style/landscape-sunset.webp',
    ),
    ActivityPicture(
      id: 'landscape-volcano',
      label: 'Volcano',
      asset: 'assets/images/photo_style/landscape-volcano.webp',
    ),
    ActivityPicture(
      id: 'landscape-waterfall',
      label: 'Waterfall',
      asset: 'assets/images/photo_style/landscape-waterfall.webp',
    ),
    ActivityPicture(
      id: 'landscape-wildflowers',
      label: 'Wildflowers',
      asset: 'assets/images/photo_style/landscape-wildflowers.webp',
    ),
    ActivityPicture(
      id: 'mountain-fuji',
      label: 'Mount Fuji',
      asset: 'assets/images/photo_style/mountain-fuji.webp',
    ),
    ActivityPicture(
      id: 'mountain-hills',
      label: 'Autumn hills',
      asset: 'assets/images/photo_style/mountain-hills.webp',
    ),
    ActivityPicture(
      id: 'mountain-misty',
      label: 'Misty hills',
      asset: 'assets/images/photo_style/mountain-misty.webp',
    ),
    ActivityPicture(
      id: 'mountain-rocky',
      label: 'Rocky mountain',
      asset: 'assets/images/photo_style/mountain-rocky.webp',
    ),
    ActivityPicture(
      id: 'mountain-valley',
      label: 'House in the mountains',
      asset: 'assets/images/photo_style/mountain-valley.webp',
    ),
  ],
};

/// Photo-style pictures of a thing the picture library already names: they
/// take that translated name.
const momentsPhotoStyleSameName = <String, String>{
  'landscape-waterfall': 'waterfall',
  'flower-sunflower': 'sunflower',
  'farm-rabbit': 'rabbit',
  'farm-cow': 'cow',
  'farm-goat': 'goat',
  'farm-horse': 'horse',
  'farm-pig': 'pig',
  'safari-elephant': 'elephant',
  'safari-fox': 'fox',
  'safari-lion': 'lion',
  'safari-macaw': 'parrot',
  'safari-squirrel': 'squirrel',
  'safari-zebra': 'zebra',
};

/// The translated name of a photo-style picture that has one of its own.
String? momentsPhotoStyleName(AppLocalizations l10n, String id) => switch (id) {
  'car-red-small' => l10n.momentsPictureCarRedSmall,
  'car-1960s' => l10n.momentsPictureCar1960s,
  'car-black' => l10n.momentsPictureCarBlack,
  'car-blue-estate' => l10n.momentsPictureCarBlueEstate,
  'car-blue-open' => l10n.momentsPictureCarBlueOpen,
  'car-green-pickup' => l10n.momentsPictureCarGreenPickup,
  'car-orange' => l10n.momentsPictureCarOrange,
  'car-striped' => l10n.momentsPictureCarStriped,
  'car-white-suv' => l10n.momentsPictureCarWhiteSuv,
  'car-yellow' => l10n.momentsPictureCarYellow,
  'landscape-aurora' => l10n.momentsPictureLandscapeAurora,
  'landscape-beach' => l10n.momentsPictureLandscapeBeach,
  'landscape-canyon' => l10n.momentsPictureLandscapeCanyon,
  'landscape-cliff' => l10n.momentsPictureLandscapeCliff,
  'landscape-coral' => l10n.momentsPictureLandscapeCoral,
  'landscape-desert' => l10n.momentsPictureLandscapeDesert,
  'landscape-forest' => l10n.momentsPictureLandscapeForest,
  'landscape-iceberg' => l10n.momentsPictureLandscapeIceberg,
  'landscape-lake' => l10n.momentsPictureLandscapeLake,
  'landscape-rainforest' => l10n.momentsPictureLandscapeRainforest,
  'landscape-range' => l10n.momentsPictureLandscapeRange,
  'landscape-river' => l10n.momentsPictureLandscapeRiver,
  'landscape-savannah' => l10n.momentsPictureLandscapeSavannah,
  'landscape-snow' => l10n.momentsPictureLandscapeSnow,
  'landscape-sunset' => l10n.momentsPictureLandscapeSunset,
  'landscape-volcano' => l10n.momentsPictureLandscapeVolcano,
  'landscape-wildflowers' => l10n.momentsPictureLandscapeWildflowers,
  'mountain-fuji' => l10n.momentsPictureMountainFuji,
  'mountain-hills' => l10n.momentsPictureMountainHills,
  'mountain-misty' => l10n.momentsPictureMountainMisty,
  'mountain-peak' => l10n.momentsPictureMountainPeak,
  'mountain-rocky' => l10n.momentsPictureMountainRocky,
  'mountain-valley' => l10n.momentsPictureMountainValley,
  'flower-rose' => l10n.momentsPictureFlowerRose,
  'flower-anthurium' => l10n.momentsPictureFlowerAnthurium,
  'flower-chrysanthemum' => l10n.momentsPictureFlowerChrysanthemum,
  'flower-delphinium' => l10n.momentsPictureFlowerDelphinium,
  'flower-frangipani' => l10n.momentsPictureFlowerFrangipani,
  'flower-hibiscus' => l10n.momentsPictureFlowerHibiscus,
  'flower-hydrangea' => l10n.momentsPictureFlowerHydrangea,
  'flower-plumeria' => l10n.momentsPictureFlowerPlumeria,
  'flower-saraca' => l10n.momentsPictureFlowerSaraca,
  'dessert-pancakes' => l10n.momentsPictureDessertPancakes,
  'dessert-caramel-cake' => l10n.momentsPictureDessertCaramelCake,
  'dessert-crepe' => l10n.momentsPictureDessertCrepe,
  'dessert-macarons' => l10n.momentsPictureDessertMacarons,
  'dessert-pastries' => l10n.momentsPictureDessertPastries,
  'dessert-sundae' => l10n.momentsPictureDessertSundae,
  'street-bao' => l10n.momentsPictureStreetBao,
  'street-burger' => l10n.momentsPictureStreetBurger,
  'street-dumplings' => l10n.momentsPictureStreetDumplings,
  'street-pancake-roll' => l10n.momentsPictureStreetPancakeRoll,
  'street-pizza' => l10n.momentsPictureStreetPizza,
  'street-ramen' => l10n.momentsPictureStreetRamen,
  'street-samosa' => l10n.momentsPictureStreetSamosa,
  'street-satay' => l10n.momentsPictureStreetSatay,
  'street-taco' => l10n.momentsPictureStreetTaco,
  'street-takoyaki' => l10n.momentsPictureStreetTakoyaki,
  'farm-buffalo' => l10n.momentsPictureFarmBuffalo,
  'farm-duck' => l10n.momentsPictureFarmDuck,
  'farm-rooster' => l10n.momentsPictureFarmRooster,
  'safari-cheetah' => l10n.momentsPictureSafariCheetah,
  'safari-crocodile' => l10n.momentsPictureSafariCrocodile,
  'safari-jaguar' => l10n.momentsPictureSafariJaguar,
  'safari-peacock' => l10n.momentsPictureSafariPeacock,
  'safari-polar-bear' => l10n.momentsPictureSafariPolarBear,
  'safari-raccoon' => l10n.momentsPictureSafariRaccoon,
  'safari-rhino' => l10n.momentsPictureSafariRhino,
  'safari-tiger' => l10n.momentsPictureSafariTiger,
  'safari-turtle' => l10n.momentsPictureSafariTurtle,
  'safari-wolf' => l10n.momentsPictureSafariWolf,
  _ => null,
};
