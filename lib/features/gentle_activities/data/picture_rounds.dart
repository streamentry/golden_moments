import 'dart:math';

import 'package:golden_moments/features/gentle_activities/data/board_pictures.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';

/// Where the second board of a game of single pictures is kept. The first one
/// uses the key itself, as the only board of earlier versions did: a board one
/// of them left unfinished opens as round 1. Never change either.
String momentsSecondRoundKey(String sessionKey) => '$sessionKey-round-2';

/// Which single pictures the three rounds of a game show. The pictures of
/// [pool] that have not been in this game come first, then of those the ones
/// that were not in the game before it; one comes back only when the others
/// are too few. The number on a board is never made smaller to avoid that.
class MomentsPictureRounds {
  new(this.pool, {Set<String> before = const {}, Random? random})
    : _before = {...before},
      _random = random ?? Random();

  final List<ActivityPicture> pool;
  final Set<String> _before;
  final Random _random;

  /// Shown in this game, on a board or large.
  final Set<String> shown = {};

  /// Shown on its own after a round.
  final Set<String> _large = {};

  /// Files that cannot be opened; never picked.
  final Set<String> _unreadable = {};

  List<ActivityPicture> get usable => [
    for (final picture in pool)
      if (!_unreadable.contains(picture.id)) picture,
  ];

  /// What a round had on its board, once it is finished.
  void played(Iterable<String> ids, {Iterable<String> unreadable = const []}) {
    _unreadable.addAll(unreadable);
    shown.addAll(ids);
  }

  /// The [count] pictures of the first board, chosen so that the second can
  /// do without things that look alike too, where the set allows it.
  List<ActivityPicture> first(int count) {
    var best = _pick(count, shown);
    var alike = _alikeIn(best, count);
    for (var i = 0; i < 20 && alike > 0; i++) {
      final other = _pick(count, shown);
      final otherAlike = _alikeIn(other, count);
      if (otherAlike < alike) (best, alike) = (other, otherAlike);
    }
    return best;
  }

  /// The [count] pictures of the second board.
  List<ActivityPicture> second(int count) => _pick(count, shown);

  int _alikeIn(List<ActivityPicture> first, int count) =>
      _alike(first) +
      _alike(_pick(count, {...shown, for (final p in first) p.id}));

  static int _alike(List<ActivityPicture> board) {
    final ids = {for (final p in board) p.id};
    return momentsLookAlikes
        .where((group) => group.where(ids.contains).length > 1)
        .length;
  }

  List<ActivityPicture> _pick(int count, Set<String> shown) {
    final shuffled = usable..shuffle(_random);
    final board = <ActivityPicture>[];
    for (final (seen, last) in const [
      (false, false),
      (false, true),
      (true, false),
      (true, true),
    ]) {
      board.addAll(
        momentsDifferentPictures(
          shuffled.where(
            (p) =>
                shown.contains(p.id) == seen && _before.contains(p.id) == last,
          ),
          count - board.length,
          chosen: board,
        ),
      );
    }
    return board;
  }

  /// One of the pictures of a board, to look at after the round; null
  /// when none of them can be shown.
  ActivityPicture? largeOf(
    Iterable<String> board,
    List<ActivityPicture> known, {
    Iterable<String> unreadable = const [],
  }) {
    _unreadable.addAll(unreadable);
    final readable = [
      for (final id in board)
        if (!_unreadable.contains(id))
          for (final picture in known)
            if (picture.id == id) picture,
    ];
    final picture =
        readable.where((p) => !_large.contains(p.id)).firstOrNull ??
        readable.firstOrNull;
    if (picture != null) _large.add(picture.id);
    return picture;
  }

  /// The one picture of the third round.
  ActivityPicture? last() {
    final order = usable..shuffle(_random);
    // The fewer reasons against a picture, the better.
    int against(ActivityPicture p) =>
        (_large.contains(p.id) ? 4 : 0) +
        (shown.contains(p.id) ? 2 : 0) +
        (_before.contains(p.id) ? 1 : 0);
    ActivityPicture? best;
    for (final picture in order) {
      if (best == null || against(picture) < against(best)) best = picture;
    }
    if (best != null) shown.add(best.id);
    return best;
  }
}
