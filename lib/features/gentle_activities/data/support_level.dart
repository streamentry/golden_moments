import 'package:flutter/foundation.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_preferences.dart';

/// One numbered "Support level" of the carer area (Moments redesign): a name
/// for a choice of board size and whether pictures start face up. It writes
/// only the existing [GentlePreferences] fields; nothing is stored under a
/// level of its own.
@immutable
class SupportLevel {
  const new(
    this.number, {
    required this.pairs,
    this.keepVisible,
    this.comingSoon = false,
  });

  final int number;

  /// Picture pairs on the board.
  final int pairs;

  /// Pictures start face up (true) or face down (false); null leaves the
  /// saved choice as it is.
  final bool? keepVisible;

  /// Shown as "Coming soon" and not offered: a scene round has three things,
  /// so a board of 4 or 6 pairs has nothing to be played with yet.
  final bool comingSoon;

  int get pictures => pairs * 2;

  /// The levels, easiest first.
  static const all = [
    SupportLevel(1, pairs: 2, keepVisible: true),
    SupportLevel(2, pairs: 3, keepVisible: true),
    SupportLevel(3, pairs: 2, keepVisible: false),
    SupportLevel(4, pairs: 3, keepVisible: false),
    SupportLevel(5, pairs: 4, comingSoon: true),
    SupportLevel(6, pairs: 6, comingSoon: true),
  ];

  /// The level that matches saved choices; never null for a valid
  /// [GentlePreferences.pairs]. Levels 5 and 6 are not offered, so a board of
  /// 4 or 6 pairs saved by one plays as 3 pairs, face up or down as it was
  /// saved; the saved data itself is left as it is.
  static SupportLevel of(GentlePreferences prefs) {
    final pairs = prefs.pairs > 3 ? 3 : prefs.pairs;
    for (final level in all) {
      if (level.pairs == pairs &&
          (level.keepVisible ?? prefs.keepVisible) == prefs.keepVisible) {
        return level;
      }
    }
    return all.first;
  }

  /// The choices after picking this level.
  GentlePreferences applyTo(GentlePreferences prefs) =>
      prefs.copyWith(pairs: pairs, keepVisible: keepVisible);
}
