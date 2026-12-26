/// How many pictures a carer can put on a Picture pairs board (Moments
/// redesign). This is the one place that says which boards are offered:
/// change a list here and the carer area, the game and the scenes follow.
///
/// Counted in pairs, as `GentlePreferences.pairs` is saved; the carer sees
/// twice the number. Whether pictures start face up or face down is a
/// separate choice, and every count works both ways.
///
/// The largest board on each device follows from tile size on the smallest
/// screen (product owner Tuấn, 2026-12-24); it has not been tried with
/// players yet.
library;

/// 4, 6, 8, 12 or 16 pictures.
const momentsPhonePairChoices = [2, 3, 4, 6, 8];

/// 4, 6, 8, 12, 16 or 24 pictures.
const momentsTabletPairChoices = [2, 3, 4, 6, 8, 12];

List<int> momentsPairChoices({required bool tablet}) =>
    tablet ? momentsTabletPairChoices : momentsPhonePairChoices;

/// The number of pairs a board really has: the carer's saved choice
/// [wanted], or the largest offered count below it when this device does not
/// offer it (24 pictures saved on an iPad, opened on a phone) or the set has
/// only [available] pictures. The saved choice itself is never changed. 0
/// when [available] is too few for any board.
int momentsPairsFor(int wanted, {required bool tablet, int? available}) {
  var pairs = 0;
  for (final choice in momentsPairChoices(tablet: tablet)) {
    if (available != null && choice > available) break;
    if (choice <= wanted || pairs == 0) pairs = choice;
  }
  return pairs;
}
