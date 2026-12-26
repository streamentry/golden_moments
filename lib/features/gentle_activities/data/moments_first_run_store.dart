import 'package:shared_preferences/shared_preferences.dart';

/// Who plays with the carer, chosen in step 1 of the first run.
enum MomentsWhoPlays {
  mumDad('mum_dad'),
  grandparent('grandparent'),
  partner('partner'),
  someoneElse('someone_else');

  new(this.value);

  /// The saved text.
  final String value;

  static MomentsWhoPlays? fromValue(Object? value) {
    for (final who in values) {
      if (who.value == value) return who;
    }
    return null;
  }
}

/// What the first run (`GM_REDESIGN`) keeps, on this device only: whether it
/// has been finished, who plays and which themes they enjoy. Each has its own
/// new key, so no existing saved data changes. Reading and writing never
/// throw; data that cannot be read counts as "not chosen".
class MomentsFirstRunStore {
  const new();

  static const doneKey = 'moments_first_run_done_v1';
  static const whoPlaysKey = 'moments_who_plays_v1';
  static const interestsKey = 'moments_interests_v1';

  /// The interests last read or saved in this run, so a screen can order its
  /// themes at once. Empty until read.
  static List<String> lastKnownInterests = const [];

  Future<bool> isDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Anything but a real true (bad data) counts as not finished.
      return prefs.get(doneKey) == true;
    } on Object {
      // Cannot tell: do not show a first run that may already have been seen.
      return true;
    }
  }

  /// Returns false when it could not be saved.
  Future<bool> markDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setBool(doneKey, true);
    } on Object {
      return false;
    }
  }

  Future<MomentsWhoPlays?> loadWhoPlays() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return MomentsWhoPlays.fromValue(prefs.get(whoPlaysKey));
    } on Object {
      return null;
    }
  }

  /// Saves the choice; null removes it. Returns false when it failed.
  Future<bool> saveWhoPlays(MomentsWhoPlays? who) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (who == null) return await prefs.remove(whoPlaysKey);
      return await prefs.setString(whoPlaysKey, who.value);
    } on Object {
      return false;
    }
  }

  /// The chosen theme ids, without repeats; anything unreadable is dropped.
  Future<List<String>> loadInterests() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.get(interestsKey);
      if (raw is! List) return lastKnownInterests = const [];
      final ids = <String>[];
      for (final item in raw) {
        if (item is String && item.isNotEmpty && !ids.contains(item)) {
          ids.add(item);
        }
      }
      return lastKnownInterests = List.unmodifiable(ids);
    } on Object {
      return const [];
    }
  }

  /// Returns false when the choice could not be saved.
  Future<bool> saveInterests(List<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setStringList(interestsKey, ids);
      if (saved) lastKnownInterests = List.unmodifiable(ids);
      return saved;
    } on Object {
      return false;
    }
  }
}
