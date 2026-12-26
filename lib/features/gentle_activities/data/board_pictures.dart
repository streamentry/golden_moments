import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';

/// Things that are easy to take for one another on a small tile, by picture
/// id. A board takes at most one of each group while the set has others to
/// give, so two tiles that look the same are the pair.
const momentsLookAlikes = <Set<String>>[
  {'teacup', 'coffee-cup'},
  {'teapot', 'kettle', 'coffee-pot'},
  {'mixing-bowl', 'soup-bowl', 'salad-bowl'},
  {'wooden-spoon', 'ladle'},
  {'jam-jar', 'honey-jar'},
  {'bread', 'bread-roll', 'potato'},
  {'cake', 'cake-stand', 'cupcake'},
  {'tomato', 'apple', 'pomegranate', 'plum'},
  {'orange', 'peach', 'mango'},
  {'tree', 'broccoli'},
  {'milk-jug', 'lemonade'},
  {'duck', 'goose', 'swan'},
  {'horse', 'donkey'},
  {'squirrel', 'chipmunk'},
  {'fish', 'goldfish'},
  {'bird', 'robin'},
  {'guitar', 'violin', 'ukulele', 'cello', 'double-bass'},
  {'drum', 'snare-drum', 'tambourine'},
  {'clarinet', 'recorder'},
  {'cowbell', 'handbells'},
  {'bucket', 'bucket-and-spade'},
  {'umbrella', 'beach-umbrella'},
  {'rowing-boat', 'kayak'},
  {'steamship', 'ferry'},
  {'suitcase', 'travel-trunk'},
  {'car', 'taxi'},
  {'tram', 'cable-car'},
  {'compass', 'pocket-watch', 'station-clock', 'clock', 'alarm-clock'},
  {'books', 'bookshelf'},
  {'ball-of-wool', 'knitting'},
  {'button-tin', 'button-jar'},
  {'sun', 'sunrise'},
  {'mountain', 'waterfall'},
  {'shop-bell', 'school-bell'},
  {'postbag', 'flour-sack'},
  // Photo-style pictures, compared side by side at the size of a phone's
  // smallest tile.
  {'flower-anthurium', 'flower-hibiscus'},
  {'flower-chrysanthemum', 'flower-saraca'},
  {'dessert-crepe', 'dessert-pastries'},
  {'street-pancake-roll', 'street-pizza'},
  {'street-dumplings', 'street-takoyaki'},
  {'street-samosa', 'street-satay'},
  {'farm-goat', 'farm-horse'},
  {'farm-buffalo', 'safari-elephant', 'safari-rhino'},
  {'safari-cheetah', 'safari-jaguar'},
  {'safari-raccoon', 'safari-wolf'},
  {'safari-fox', 'safari-squirrel'},
  {'car-black', 'car-blue-estate'},
  {'car-orange', 'car-red-small'},
  {'car-striped', 'car-white-suv'},
  {
    'landscape-iceberg',
    'landscape-range',
    'landscape-volcano',
    'mountain-fuji',
    'mountain-peak',
    'mountain-rocky',
  },
  {'landscape-canyon', 'landscape-desert'},
  {'landscape-forest', 'landscape-rainforest'},
  {'landscape-lake', 'landscape-river'},
  {'landscape-snow', 'mountain-valley'},
  {'landscape-sunset', 'mountain-misty'},
  // The old days, compared the same way.
  {'old-travel-eu-family-car', 'old-travel-eu-small-car'},
  {'old-streets-eu-petrol-pump', 'old-streets-eu-postbox'},
  {'old-music-asia-moon-lute', 'old-music-asia-two-string-fiddle'},
];

/// The first [count] pictures of [from] to put beside [chosen] on one board:
/// no picture twice, and no two that look alike ([momentsLookAlikes]) unless
/// the set has nothing else left. May be fewer than [count] when [from] is
/// too small.
List<ActivityPicture> momentsDifferentPictures(
  Iterable<ActivityPicture> from,
  int count, {
  List<ActivityPicture> chosen = const [],
}) {
  final ids = {for (final p in chosen) p.id};
  final taken = <ActivityPicture>[];
  final second = <ActivityPicture>[];
  for (final picture in from) {
    if (ids.contains(picture.id)) continue;
    final alike = momentsLookAlikes.any(
      (group) => group.contains(picture.id) && group.any(ids.contains),
    );
    if (alike) {
      second.add(picture);
    } else if (taken.length < count) {
      taken.add(picture);
      ids.add(picture.id);
    }
  }
  for (final picture in second) {
    if (taken.length >= count) break;
    if (ids.add(picture.id)) taken.add(picture);
  }
  return taken;
}
