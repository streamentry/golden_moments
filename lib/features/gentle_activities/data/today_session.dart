import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How many rounds a Today session has.
const int todayRoundCount = 3;

/// Where the Today session (`GM_REDESIGN`) has got to: the step the person
/// is on. Three rounds walk round one garden: pairs, a picture moment, pairs,
/// a picture moment, then looking together; [end] is the finish.
enum TodayStep {
  round1,
  moment1,
  round2,
  moment2,
  look3,
  end;

  /// The 1-based round this step belongs to, 3 at the most.
  int get round => switch (this) {
    round1 || moment1 => 1,
    round2 || moment2 => 2,
    look3 || end => 3,
  };

  /// The step after this one; [end] stays at the end.
  TodayStep get next => this == end ? end : TodayStep.values[index + 1];
}

/// An unfinished Today session. It holds the step only: no score, time,
/// count or file path.
@immutable
class TodayProgress {
  const new(this.step);

  /// Returns null for anything that is not a well-formed current record.
  static TodayProgress? fromJson(Object? json) {
    if (json is! Map || json['v'] != schemaVersion) return null;
    final name = json['step'];
    if (name is! String) return null;
    for (final step in TodayStep.values) {
      if (step.name == name) return TodayProgress(step);
    }
    return null;
  }

  static const int schemaVersion = 1;

  final TodayStep step;

  /// Whether there is something to carry on with.
  bool get unfinished => step != TodayStep.end;

  Map<String, Object> toJson() => {'v': schemaVersion, 'step': step.name};

  @override
  bool operator ==(Object other) =>
      other is TodayProgress && other.step == step;

  @override
  int get hashCode => step.hashCode;
}

/// Local-only persistence for [TodayProgress] under its own key. Every
/// failure means "no progress"; nothing here can block play. Corrupt data
/// reads as nothing and is left where it is.
class TodayProgressStore {
  const new();

  static const String storageKey = 'moments_today_progress_v1';

  /// The saved progress, or null when there is none or it cannot be read.
  Future<TodayProgress?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null) return null;
      return TodayProgress.fromJson(jsonDecode(raw));
    } on Object {
      return null;
    }
  }

  Future<bool> save(TodayProgress progress) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(storageKey, jsonEncode(progress.toJson()));
    } on Object {
      return false;
    }
  }

  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(storageKey);
    } on Object {
      // Nothing to clean up if storage is unavailable.
    }
  }
}
