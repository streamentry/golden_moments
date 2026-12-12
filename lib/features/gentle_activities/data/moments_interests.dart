import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// One thing a person may enjoy, as offered in the first run and in the carer
/// area (`GM_REDESIGN`): a painted object, a name and the theme it brings to
/// the front of the theme picker.
class MomentsInterest {
  const new({required this.themeId, required this.label, required this.image});

  /// The id of the theme this interest puts first in the theme picker.
  final String themeId;
  final String Function(AppLocalizations) label;
  final AssetImage image;
}

/// The six choices, in the order the 2 × 3 grid shows them.
const momentsInterests = <MomentsInterest>[
  MomentsInterest(
    themeId: 'animals',
    label: _animals,
    image: AssetImage('assets/images/moments/interest_dog.jpg'),
  ),
  MomentsInterest(
    themeId: 'garden',
    label: _garden,
    image: AssetImage('assets/images/moments/interest_garden.jpg'),
  ),
  MomentsInterest(
    themeId: 'kitchen',
    label: _food,
    image: AssetImage('assets/images/moments/interest_bread.jpg'),
  ),
  MomentsInterest(
    themeId: 'travel',
    label: _cars,
    image: AssetImage('assets/images/moments/interest_car.jpg'),
  ),
  MomentsInterest(
    themeId: 'music',
    label: _music,
    image: AssetImage('assets/images/moments/interest_record.jpg'),
  ),
  MomentsInterest(
    themeId: 'homelife',
    label: _homeLife,
    image: AssetImage('assets/images/moments/interest_teapot.jpg'),
  ),
];

String _animals(AppLocalizations l10n) => l10n.momentsThemeAnimals;
String _garden(AppLocalizations l10n) => l10n.momentsInterestGarden;
String _food(AppLocalizations l10n) => l10n.momentsInterestFood;
String _cars(AppLocalizations l10n) => l10n.momentsInterestCars;
String _music(AppLocalizations l10n) => l10n.momentsThemeMusic;
String _homeLife(AppLocalizations l10n) => l10n.momentsThemeHomeLife;
