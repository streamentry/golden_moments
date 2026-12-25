import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Comfort choices for the matching activity (GM-003).
///
/// Only concrete, adjustable preferences live here: how many tiles and whether
/// pictures stay visible. Nothing is derived from success, speed or mistakes,
/// and resetting never touches family photos or packs.
@immutable
class GentlePreferences {
  const new({
    this.pairs = defaultPairs,
    this.keepVisible = true,
    this.highContrast = false,
  });

  /// Reads each field on its own so one invalid value never discards the rest.
  /// Unknown newer versions and malformed data fall back to defaults.
  factory fromJson(Object? json) {
    if (json is! Map) return const GentlePreferences();
    final version = json['v'];
    if (version is! int || version < 1 || version > schemaVersion) {
      return const GentlePreferences();
    }
    final pairs = json['pairs'];
    final keepVisible = json['keepVisible'];
    // Older saved choices have no contrast field: they load with it off.
    final highContrast = json['highContrast'];
    return GentlePreferences(
      pairs: pairs is int && savedPairCounts.contains(pairs)
          ? pairs
          : defaultPairs,
      keepVisible: keepVisible is! bool || keepVisible,
      highContrast: highContrast is bool && highContrast,
    );
  }

  static const int schemaVersion = 1;
  static const String storageKey = 'gm.gentle.preferences';
  static const int defaultPairs = 2;

  /// What the classic comfort sheet offers. The Moments redesign offers its
  /// own (`support_level.dart`).
  static const List<int> pairChoices = [2, 3, 4, 6];

  /// Every count either design has ever saved. A saved one stays valid even
  /// when a device or a later version no longer offers it: the board then
  /// takes the nearest smaller size, and the saved choice is kept.
  static const Set<int> savedPairCounts = {2, 3, 4, 6, 8, 12};

  /// Number of picture pairs; the board has twice as many tiles.
  final int pairs;
  final bool keepVisible;

  /// Stronger contrast for older eyes (see gmBuildTheme). Off by default.
  final bool highContrast;

  GentlePreferences copyWith({
    int? pairs,
    bool? keepVisible,
    bool? highContrast,
  }) => GentlePreferences(
    pairs: pairs ?? this.pairs,
    keepVisible: keepVisible ?? this.keepVisible,
    highContrast: highContrast ?? this.highContrast,
  );

  Map<String, Object> toJson() => {
    'v': schemaVersion,
    'pairs': pairs,
    'keepVisible': keepVisible,
    'highContrast': highContrast,
  };

  @override
  bool operator ==(Object other) =>
      other is GentlePreferences &&
      other.pairs == pairs &&
      other.keepVisible == keepVisible &&
      other.highContrast == highContrast;

  @override
  int get hashCode => Object.hash(pairs, keepVisible, highContrast);
}

/// Local-only persistence for [GentlePreferences]. Failures fall back to the
/// defaults so the activity always starts.
class GentlePreferencesStore {
  const new();

  Future<GentlePreferences> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(GentlePreferences.storageKey);
      if (raw == null) return const GentlePreferences();
      return GentlePreferences.fromJson(jsonDecode(raw));
    } on Object {
      return const GentlePreferences();
    }
  }

  /// Returns false when the choice could not be saved; it still applies to
  /// the current session.
  Future<bool> save(GentlePreferences value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(
        GentlePreferences.storageKey,
        jsonEncode(value.toJson()),
      );
    } on Object {
      return false;
    }
  }

  /// Removes comfort choices only. Photos, packs and share state are separate.
  Future<bool> reset() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.remove(GentlePreferences.storageKey);
    } on Object {
      return false;
    }
  }
}
