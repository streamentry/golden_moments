import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How many rounds a Today session has.
const int todayRoundCount = 3;

/// Where the Today session (`GM_REDESIGN`) has got to: the step the person
/// is on. Three rounds walk round one scene: pairs, a picture moment, pairs,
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

/// An unfinished Today session: the scene it plays, the step it is on and
/// the number that picks which things of a round are on a small board. No
/// score, time, count or file path.
///
/// A record saved before scenes were picked has a step only ([sceneId] is
/// null); it cannot be carried on, so a fresh scene is picked instead.
@immutable
class TodayProgress {
  const new(this.step, {this.sceneId, this.seed = 0});

  /// Returns null for anything that is not a well-formed current record.
  static TodayProgress? fromJson(Object? json) {
    if (json is! Map || json['v'] != schemaVersion) return null;
    final name = json['step'];
    if (name is! String) return null;
    final scene = json['scene'];
    final seed = json['seed'];
    for (final step in TodayStep.values) {
      if (step.name == name) {
        return TodayProgress(
          step,
          sceneId: scene is String && scene.isNotEmpty ? scene : null,
          seed: seed is int ? seed : 0,
        );
      }
    }
    return null;
  }

  static const int schemaVersion = 1;

  final TodayStep step;

  /// The scene being played; null in a record from before scenes.
  final String? sceneId;

  /// Which of a round's three things are on a board of two; kept so a round
  /// carried on has the same two.
  final int seed;

  /// Whether there is something to carry on with.
  bool get unfinished => step != TodayStep.end;

  Map<String, Object> toJson() => {
    'v': schemaVersion,
    'step': step.name,
    'scene': ?sceneId,
    'seed': seed,
  };

  TodayProgress atStep(TodayStep step) =>
      TodayProgress(step, sceneId: sceneId, seed: seed);

  @override
  bool operator ==(Object other) =>
      other is TodayProgress &&
      other.step == step &&
      other.sceneId == sceneId &&
      other.seed == seed;

  @override
  int get hashCode => Object.hash(step, sceneId, seed);
}

/// Local-only persistence for [TodayProgress] under its own key. Every
/// failure means "no progress"; nothing here can block play. Corrupt data
/// reads as nothing and is left where it is.
class TodayProgressStore {
  const new();

  static const String storageKey = 'moments_today_progress_v1';

  /// The scene picked last time, so the next Start can pick another.
  static const String lastSceneKey = 'moments_last_scene_v1';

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

  Future<String?> loadLastScene() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.get(lastSceneKey);
      return id is String ? id : null;
    } on Object {
      return null;
    }
  }

  Future<void> saveLastScene(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(lastSceneKey, id);
    } on Object {
      // Picking the same scene again is harmless.
    }
  }
}
