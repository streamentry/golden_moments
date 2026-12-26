import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:golden_moments/shared/utils/prefs_order.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The activities a day in the history can name, in the order they are
/// listed.
enum MomentActivity {
  /// The three rounds started with Start on Home.
  todaysSession('todays_session'),

  /// The day's three pictures up to the version that moved them into Look
  /// together; days saved then keep this name.
  dailyMoment('daily_moment'),

  /// The same three pictures since then.
  todaysPictures('todays_pictures'),
  picturePairs('picture_pairs'),
  lookTogether('look_together'),
  familyPhotos('family_photos');

  new(this.id);

  /// Stable stored identifier; never rename.
  final String id;
}

/// The calendar days an activity was finished, kept on this device.
///
/// It holds days (yyyy-MM-dd) and which activities: no time of day, length,
/// count, score, streak or list of missed days. A saved record that cannot be
/// read is shown as such and is never overwritten, so nothing is reset
/// silently.
class MomentHistory extends Equatable {
  const new({required this.activityIds, required this.readable});

  /// Nothing saved yet, or nothing that could be read.
  const new empty() : activityIds = const {}, readable = true;

  /// The activity ids of each day key (yyyy-MM-dd). An id this version does
  /// not know is kept, so a newer version still finds it.
  final Map<String, Set<String>> activityIds;

  /// False when a saved record exists but cannot be read.
  final bool readable;

  /// Day keys (yyyy-MM-dd), each at most once.
  Set<String> get days => activityIds.keys.toSet();

  /// The days that are real dates, newest first, with their activities.
  List<({DateTime day, List<MomentActivity> activities})> get entries {
    final entries = <({DateTime day, List<MomentActivity> activities})>[];
    for (final MapEntry(:key, value: ids) in activityIds.entries) {
      final [y, m, d] = [for (final part in key.split('-')) int.parse(part)];
      final day = DateTime(y, m, d);
      if (day.year != y || day.month != m || day.day != d) continue;
      entries.add((
        day: day,
        activities: [
          for (final activity in MomentActivity.values)
            if (ids.contains(activity.id)) activity,
        ],
      ));
    }
    return entries..sort((a, b) => b.day.compareTo(a.day));
  }

  @override
  List<Object?> get props => [activityIds, readable];
}

/// Reads and writes the history.
///
/// Version 1 held days only, and only a Daily moment was recorded, so its
/// days read as Daily moment. Reading changes nothing. The first other
/// activity rewrites the record as version 2 in one write: the app closing
/// halfway leaves either the old record or the whole new one.
class MomentHistoryStore {
  const new({this.key = _defaultKey});

  // The name is from version 1 and stays: it is where the days are.
  static const _defaultKey = 'wellbeing.momentDays.v1';
  static const _daysOnlyVersion = 1;
  static const _activitiesVersion = 2;

  final String key;

  /// The day key for [day] in the device's own calendar: yyyy-MM-dd.
  static String dayKey(DateTime day) {
    String two(int n) => n.toString().padLeft(2, '0');
    final year = day.year.toString().padLeft(4, '0');
    return '$year-${two(day.month)}-${two(day.day)}';
  }

  static final _dayPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  Future<MomentHistory> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.get(key);
      if (raw == null) return const MomentHistory.empty();
      final parsed = raw is String ? _parse(raw) : null;
      if (parsed != null) return parsed;
    } on Object {
      // Storage failed: say so rather than show an empty history.
    }
    return const MomentHistory(activityIds: {}, readable: false);
  }

  /// Records that [activity] was finished on [day]. Returns false, and
  /// changes nothing, when the saved history cannot be read or written.
  Future<bool> markDone(
    DateTime day, {
    MomentActivity activity = MomentActivity.dailyMoment,
  }) => changePrefsInOrder((prefs) async {
    final current = await load();
    if (!current.readable) return false;
    final date = dayKey(day);
    final next = {
      ...current.activityIds,
      date: {...?current.activityIds[date], activity.id},
    };
    return await prefs.setString(key, jsonEncode(_toJson(next)));
  });

  /// Removes every saved day, including an unreadable record. Returns false
  /// when that failed; the record is then unchanged.
  Future<bool> clear() => changePrefsInOrder((prefs) => prefs.remove(key));

  /// Version 1 for as long as it says everything, so the version of the app
  /// in the store can still read it.
  static Map<String, Object> _toJson(Map<String, Set<String>> days) {
    final keys = days.keys.toList()..sort();
    final daysOnly = days.values.every(
      (ids) => ids.length == 1 && ids.first == MomentActivity.dailyMoment.id,
    );
    if (daysOnly) return {'v': _daysOnlyVersion, 'days': keys};
    return {
      'v': _activitiesVersion,
      'days': {for (final key in keys) key: days[key]!.toList()..sort()},
    };
  }

  /// Null when [raw] is not a well-formed record of a known version.
  static MomentHistory? _parse(String raw) {
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (json is! Map) return null;
    final days = json['days'];
    final activityIds = <String, Set<String>>{};
    switch (json['v']) {
      case _daysOnlyVersion when days is List:
        for (final day in days) {
          if (day is! String || !_dayPattern.hasMatch(day)) return null;
          activityIds[day] = {MomentActivity.dailyMoment.id};
        }
      case _activitiesVersion when days is Map:
        for (final MapEntry(key: day, value: ids) in days.entries) {
          if (day is! String || !_dayPattern.hasMatch(day)) return null;
          if (ids is! List || ids.any((dynamic id) => id is! String)) {
            return null;
          }
          activityIds[day] = ids.cast<String>().toSet();
        }
      default:
        return null;
    }
    return MomentHistory(activityIds: activityIds, readable: true);
  }
}
