import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/l10n/l10n.dart';

/// Where the things in a picture of The old days come from. The names are
/// saved: never rename one.
enum MomentsOldDaysRegion { europe, asia }

/// Which of them the carer wants to see (carer area › Picture styles). The
/// names are saved: never rename one.
enum MomentsOldDaysPlaces {
  mix,
  asia,
  europe;

  /// The region of the next game, when the one before had [last]: with a mix
  /// they take turns, so one game never has pictures of both.
  MomentsOldDaysRegion after(MomentsOldDaysRegion? last) => switch (this) {
    asia => MomentsOldDaysRegion.asia,
    europe => MomentsOldDaysRegion.europe,
    mix =>
      last == MomentsOldDaysRegion.europe
          ? MomentsOldDaysRegion.asia
          : MomentsOldDaysRegion.europe,
  };

  /// The region of [day]'s pictures: a fixed one, so a reminder can name the
  /// pictures of a day to come.
  MomentsOldDaysRegion on(DateTime day) => after(
    DateTime.utc(
          day.year,
          day.month,
          day.day,
        ).difference(DateTime.utc(2000)).inDays.isEven
        ? MomentsOldDaysRegion.asia
        : MomentsOldDaysRegion.europe,
  );
}

/// The pictures of The old days, by theme id and region, eight of each. They
/// look like snapshots on film but are AI-generated, not photographs
/// (`docs/old-days-image-sources.json`), so no text calls them real or old
/// photos. The first of each stands for its theme on the card.
const momentsOldDaysPictures =
    <String, Map<MomentsOldDaysRegion, List<ActivityPicture>>>{
      'old-days-home': {
        MomentsOldDaysRegion.europe: [
          ActivityPicture(
            id: 'old-home-eu-telephone',
            label: 'Telephone',
            asset: 'assets/images/old_days/old-home-eu-telephone.webp',
          ),
          ActivityPicture(
            id: 'old-home-eu-television',
            label: 'Television',
            asset: 'assets/images/old_days/old-home-eu-television.webp',
          ),
          ActivityPicture(
            id: 'old-home-eu-sewing-machine',
            label: 'Old sewing machine',
            asset: 'assets/images/old_days/old-home-eu-sewing-machine.webp',
          ),
          ActivityPicture(
            id: 'old-home-eu-kettle',
            label: 'Kettle',
            asset: 'assets/images/old_days/old-home-eu-kettle.webp',
          ),
          ActivityPicture(
            id: 'old-home-eu-armchair',
            label: 'Armchair',
            asset: 'assets/images/old_days/old-home-eu-armchair.webp',
          ),
          ActivityPicture(
            id: 'old-home-eu-clock',
            label: 'Mantel clock',
            asset: 'assets/images/old_days/old-home-eu-clock.webp',
          ),
          ActivityPicture(
            id: 'old-home-eu-teapot',
            label: 'Teapot',
            asset: 'assets/images/old_days/old-home-eu-teapot.webp',
          ),
          ActivityPicture(
            id: 'old-home-eu-fireplace',
            label: 'Fireplace with a fire',
            asset: 'assets/images/old_days/old-home-eu-fireplace.webp',
          ),
        ],
        MomentsOldDaysRegion.asia: [
          ActivityPicture(
            id: 'old-home-asia-television',
            label: 'Television',
            asset: 'assets/images/old_days/old-home-asia-television.webp',
          ),
          ActivityPicture(
            id: 'old-home-asia-fan',
            label: 'Table fan',
            asset: 'assets/images/old_days/old-home-asia-fan.webp',
          ),
          ActivityPicture(
            id: 'old-home-asia-flask',
            label: 'Flask',
            asset: 'assets/images/old_days/old-home-asia-flask.webp',
          ),
          ActivityPicture(
            id: 'old-home-asia-rice-cooker',
            label: 'Rice cooker',
            asset: 'assets/images/old_days/old-home-asia-rice-cooker.webp',
          ),
          ActivityPicture(
            id: 'old-home-asia-rattan-chair',
            label: 'Rattan chair',
            asset: 'assets/images/old_days/old-home-asia-rattan-chair.webp',
          ),
          ActivityPicture(
            id: 'old-home-asia-tea-set',
            label: 'Tea set',
            asset: 'assets/images/old_days/old-home-asia-tea-set.webp',
          ),
          ActivityPicture(
            id: 'old-home-asia-oil-lamp',
            label: 'Oil lamp',
            asset: 'assets/images/old_days/old-home-asia-oil-lamp.webp',
          ),
          ActivityPicture(
            id: 'old-home-asia-wall-clock',
            label: 'Wall clock',
            asset: 'assets/images/old_days/old-home-asia-wall-clock.webp',
          ),
        ],
      },
      'old-days-travel': {
        MomentsOldDaysRegion.europe: [
          ActivityPicture(
            id: 'old-travel-eu-family-car',
            label: 'Green and cream car',
            asset: 'assets/images/old_days/old-travel-eu-family-car.webp',
          ),
          ActivityPicture(
            id: 'old-travel-eu-small-car',
            label: 'Red car',
            asset: 'assets/images/old_days/old-travel-eu-small-car.webp',
          ),
          ActivityPicture(
            id: 'old-travel-eu-camper-van',
            label: 'Camper van',
            asset: 'assets/images/old_days/old-travel-eu-camper-van.webp',
          ),
          ActivityPicture(
            id: 'old-travel-eu-motorcycle',
            label: 'Motorcycle',
            asset: 'assets/images/old_days/old-travel-eu-motorcycle.webp',
          ),
          ActivityPicture(
            id: 'old-travel-eu-double-decker',
            label: 'Red double-decker bus',
            asset: 'assets/images/old_days/old-travel-eu-double-decker.webp',
          ),
          ActivityPicture(
            id: 'old-travel-eu-tractor',
            label: 'Tractor',
            asset: 'assets/images/old_days/old-travel-eu-tractor.webp',
          ),
          ActivityPicture(
            id: 'old-travel-eu-steam-train',
            label: 'Steam train',
            asset: 'assets/images/old_days/old-travel-eu-steam-train.webp',
          ),
          ActivityPicture(
            id: 'old-travel-eu-racing-bicycle',
            label: 'Bicycle',
            asset: 'assets/images/old_days/old-travel-eu-racing-bicycle.webp',
          ),
        ],
        MomentsOldDaysRegion.asia: [
          ActivityPicture(
            id: 'old-travel-asia-cyclo',
            label: 'Pedal rickshaw',
            asset: 'assets/images/old_days/old-travel-asia-cyclo.webp',
          ),
          ActivityPicture(
            id: 'old-travel-asia-moped',
            label: 'Moped',
            asset: 'assets/images/old_days/old-travel-asia-moped.webp',
          ),
          ActivityPicture(
            id: 'old-travel-asia-tuk-tuk',
            label: 'Tuk-tuk',
            asset: 'assets/images/old_days/old-travel-asia-tuk-tuk.webp',
          ),
          ActivityPicture(
            id: 'old-travel-asia-bicycle',
            label: 'Bicycle',
            asset: 'assets/images/old_days/old-travel-asia-bicycle.webp',
          ),
          ActivityPicture(
            id: 'old-travel-asia-car',
            label: 'Yellow car',
            asset: 'assets/images/old_days/old-travel-asia-car.webp',
          ),
          ActivityPicture(
            id: 'old-travel-asia-boat',
            label: 'Wooden boat',
            asset: 'assets/images/old_days/old-travel-asia-boat.webp',
          ),
          ActivityPicture(
            id: 'old-travel-asia-tram',
            label: 'Tram',
            asset: 'assets/images/old_days/old-travel-asia-tram.webp',
          ),
          ActivityPicture(
            id: 'old-travel-asia-bus',
            label: 'Bus',
            asset: 'assets/images/old_days/old-travel-asia-bus.webp',
          ),
        ],
      },
      'old-days-streets': {
        MomentsOldDaysRegion.europe: [
          ActivityPicture(
            id: 'old-streets-eu-telephone-box',
            label: 'Red telephone box',
            asset: 'assets/images/old_days/old-streets-eu-telephone-box.webp',
          ),
          ActivityPicture(
            id: 'old-streets-eu-postbox',
            label: 'Postbox',
            asset: 'assets/images/old_days/old-streets-eu-postbox.webp',
          ),
          ActivityPicture(
            id: 'old-streets-eu-milk-float',
            label: 'Milk float',
            asset: 'assets/images/old_days/old-streets-eu-milk-float.webp',
          ),
          ActivityPicture(
            id: 'old-streets-eu-market-stall',
            label: 'Market stall',
            asset: 'assets/images/old_days/old-streets-eu-market-stall.webp',
          ),
          ActivityPicture(
            id: 'old-streets-eu-petrol-pump',
            label: 'Petrol pump',
            asset: 'assets/images/old_days/old-streets-eu-petrol-pump.webp',
          ),
          ActivityPicture(
            id: 'old-streets-eu-ice-cream-van',
            label: 'Ice cream van',
            asset: 'assets/images/old_days/old-streets-eu-ice-cream-van.webp',
          ),
          ActivityPicture(
            id: 'old-streets-eu-milk-bottles',
            label: 'Milk bottles',
            asset: 'assets/images/old_days/old-streets-eu-milk-bottles.webp',
          ),
          ActivityPicture(
            id: 'old-streets-eu-deckchairs',
            label: 'Deckchairs',
            asset: 'assets/images/old_days/old-streets-eu-deckchairs.webp',
          ),
        ],
        MomentsOldDaysRegion.asia: [
          ActivityPicture(
            id: 'old-streets-asia-bicycles',
            label: 'Bicycles by a wall',
            asset: 'assets/images/old_days/old-streets-asia-bicycles.webp',
          ),
          ActivityPicture(
            id: 'old-streets-asia-noodle-cart',
            label: 'Noodle cart',
            asset: 'assets/images/old_days/old-streets-asia-noodle-cart.webp',
          ),
          ActivityPicture(
            id: 'old-streets-asia-fruit-baskets',
            label: 'Baskets of fruit',
            asset: 'assets/images/old_days/old-streets-asia-fruit-baskets.webp',
          ),
          ActivityPicture(
            id: 'old-streets-asia-barber-chair',
            label: 'Barber’s chair',
            asset: 'assets/images/old_days/old-streets-asia-barber-chair.webp',
          ),
          ActivityPicture(
            id: 'old-streets-asia-lanterns',
            label: 'Red lanterns',
            asset: 'assets/images/old_days/old-streets-asia-lanterns.webp',
          ),
          ActivityPicture(
            id: 'old-streets-asia-ice-cream-cart',
            label: 'Ice cream cart',
            asset:
                'assets/images/old_days/old-streets-asia-ice-cream-cart.webp',
          ),
          ActivityPicture(
            id: 'old-streets-asia-shophouse',
            label: 'Old town house',
            asset: 'assets/images/old_days/old-streets-asia-shophouse.webp',
          ),
          ActivityPicture(
            id: 'old-streets-asia-sugar-cane-press',
            label: 'Sugar cane press',
            asset:
                'assets/images/old_days/old-streets-asia-sugar-cane-press.webp',
          ),
        ],
      },
      'old-days-music': {
        MomentsOldDaysRegion.europe: [
          ActivityPicture(
            id: 'old-music-eu-cassette-player',
            label: 'Cassette player',
            asset: 'assets/images/old_days/old-music-eu-cassette-player.webp',
          ),
          ActivityPicture(
            id: 'old-music-eu-record-player',
            label: 'Record player with a vinyl record',
            asset: 'assets/images/old_days/old-music-eu-record-player.webp',
          ),
          ActivityPicture(
            id: 'old-music-eu-piano',
            label: 'Upright piano',
            asset: 'assets/images/old_days/old-music-eu-piano.webp',
          ),
          ActivityPicture(
            id: 'old-music-eu-guitar',
            label: 'Acoustic guitar',
            asset: 'assets/images/old_days/old-music-eu-guitar.webp',
          ),
          ActivityPicture(
            id: 'old-music-eu-radio',
            label: 'Old radio',
            asset: 'assets/images/old_days/old-music-eu-radio.webp',
          ),
          ActivityPicture(
            id: 'old-music-eu-accordion',
            label: 'Accordion',
            asset: 'assets/images/old_days/old-music-eu-accordion.webp',
          ),
          ActivityPicture(
            id: 'old-music-eu-jukebox',
            label: 'Jukebox',
            asset: 'assets/images/old_days/old-music-eu-jukebox.webp',
          ),
          ActivityPicture(
            id: 'old-music-eu-reel-tape-recorder',
            label: 'Tape recorder',
            asset:
                'assets/images/old_days/old-music-eu-reel-tape-recorder.webp',
          ),
        ],
        MomentsOldDaysRegion.asia: [
          ActivityPicture(
            id: 'old-music-asia-record-player',
            label: 'Record player with a vinyl record',
            asset: 'assets/images/old_days/old-music-asia-record-player.webp',
          ),
          ActivityPicture(
            id: 'old-music-asia-radio-cassette',
            label: 'Cassette player',
            asset: 'assets/images/old_days/old-music-asia-radio-cassette.webp',
          ),
          ActivityPicture(
            id: 'old-music-asia-radio',
            label: 'Old radio',
            asset: 'assets/images/old_days/old-music-asia-radio.webp',
          ),
          ActivityPicture(
            id: 'old-music-asia-moon-lute',
            label: 'Moon lute',
            asset: 'assets/images/old_days/old-music-asia-moon-lute.webp',
          ),
          ActivityPicture(
            id: 'old-music-asia-zither',
            label: 'Zither',
            asset: 'assets/images/old_days/old-music-asia-zither.webp',
          ),
          ActivityPicture(
            id: 'old-music-asia-bamboo-flute',
            label: 'Bamboo flute',
            asset: 'assets/images/old_days/old-music-asia-bamboo-flute.webp',
          ),
          ActivityPicture(
            id: 'old-music-asia-drum',
            label: 'Drum',
            asset: 'assets/images/old_days/old-music-asia-drum.webp',
          ),
          ActivityPicture(
            id: 'old-music-asia-two-string-fiddle',
            label: 'Two-string fiddle',
            asset:
                'assets/images/old_days/old-music-asia-two-string-fiddle.webp',
          ),
        ],
      },
    };

/// The things of all four themes of a region, for Look together.
final Map<MomentsOldDaysRegion, List<ActivityPicture>> momentsOldDaysAll = {
  for (final region in MomentsOldDaysRegion.values)
    region: [
      for (final theme in momentsOldDaysPictures.values) ...theme[region]!,
    ],
};

/// Pictures that show something the app already has a name for, by id.
const momentsOldDaysSameName = <String, String>{
  'old-home-eu-telephone': 'telephone',
  'old-home-eu-sewing-machine': 'sewing-machine',
  'old-home-eu-kettle': 'kettle',
  'old-home-eu-armchair': 'armchair',
  'old-home-eu-clock': 'clock',
  'old-home-eu-teapot': 'teapot',
  'old-home-eu-fireplace': 'fireplace',
  'old-home-asia-flask': 'thermos-flask',
  'old-travel-eu-family-car': 'car-1960s',
  'old-travel-eu-small-car': 'car-red-small',
  'old-travel-eu-camper-van': 'camper-van',
  'old-travel-eu-tractor': 'tractor',
  'old-travel-eu-steam-train': 'train',
  'old-travel-eu-racing-bicycle': 'bicycle',
  'old-travel-asia-bicycle': 'bicycle',
  'old-travel-asia-car': 'car-yellow',
  'old-travel-asia-tram': 'tram',
  'old-travel-asia-bus': 'bus',
  'old-streets-eu-postbox': 'postbox',
  'old-streets-eu-petrol-pump': 'petrol-pump',
  'old-music-eu-record-player': 'record-player',
  'old-music-asia-record-player': 'record-player',
  'old-music-eu-piano': 'piano',
  'old-music-eu-guitar': 'guitar',
  'old-music-eu-radio': 'radio',
  'old-music-asia-radio': 'radio',
  'old-music-eu-accordion': 'accordion',
  'old-music-eu-jukebox': 'jukebox',
  'old-music-asia-drum': 'drum',
};

/// The translated name of a picture of The old days that has one of its own.
String? momentsOldDaysName(AppLocalizations l10n, String id) => switch (id) {
  'old-home-eu-television' ||
  'old-home-asia-television' => l10n.momentsPictureOldTelevision,
  'old-travel-eu-motorcycle' => l10n.momentsPictureOldMotorcycle,
  'old-travel-eu-double-decker' => l10n.momentsPictureOldDoubleDecker,
  'old-streets-eu-telephone-box' => l10n.momentsPictureOldTelephoneBox,
  'old-streets-eu-milk-float' => l10n.momentsPictureOldMilkFloat,
  'old-streets-eu-market-stall' => l10n.momentsPictureOldMarketStall,
  'old-streets-eu-ice-cream-van' => l10n.momentsPictureOldIceCreamVan,
  'old-streets-eu-milk-bottles' => l10n.momentsPictureOldMilkBottles,
  'old-streets-eu-deckchairs' => l10n.momentsPictureOldDeckchairs,
  'old-music-eu-reel-tape-recorder' => l10n.momentsPictureOldTapeRecorder,
  'old-music-eu-cassette-player' ||
  'old-music-asia-radio-cassette' => l10n.momentsPictureOldCassettePlayer,
  'old-travel-asia-moped' => l10n.momentsPictureOldMoped,
  'old-travel-asia-cyclo' => l10n.momentsPictureOldCyclo,
  'old-travel-asia-tuk-tuk' => l10n.momentsPictureOldTukTuk,
  'old-travel-asia-boat' => l10n.momentsPictureOldWoodenBoat,
  'old-home-asia-fan' => l10n.momentsPictureOldTableFan,
  'old-home-asia-rice-cooker' => l10n.momentsPictureOldRiceCooker,
  'old-home-asia-rattan-chair' => l10n.momentsPictureOldRattanChair,
  'old-home-asia-tea-set' => l10n.momentsPictureOldTeaSet,
  'old-home-asia-oil-lamp' => l10n.momentsPictureOldOilLamp,
  'old-home-asia-wall-clock' => l10n.momentsPictureOldWallClock,
  'old-streets-asia-noodle-cart' => l10n.momentsPictureOldNoodleCart,
  'old-streets-asia-fruit-baskets' => l10n.momentsPictureOldFruitBaskets,
  'old-streets-asia-barber-chair' => l10n.momentsPictureOldBarberChair,
  'old-streets-asia-lanterns' => l10n.momentsPictureOldLanterns,
  'old-streets-asia-ice-cream-cart' => l10n.momentsPictureOldIceCreamCart,
  'old-streets-asia-shophouse' => l10n.momentsPictureOldOldTownHouse,
  'old-streets-asia-sugar-cane-press' => l10n.momentsPictureOldSugarCanePress,
  'old-streets-asia-bicycles' => l10n.momentsPictureOldBicyclesByWall,
  'old-music-asia-moon-lute' => l10n.momentsPictureOldMoonLute,
  'old-music-asia-zither' => l10n.momentsPictureOldZither,
  'old-music-asia-bamboo-flute' => l10n.momentsPictureOldBambooFlute,
  'old-music-asia-two-string-fiddle' => l10n.momentsPictureOldTwoStringFiddle,
  _ => null,
};
