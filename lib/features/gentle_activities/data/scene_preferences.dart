import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/shared/utils/prefs_order.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// At least this many scenes always stay in the activities, so Start, the
/// scene list and Daily moment never run out (product owner Tuấn,
/// 2026-12-19).
const momentsMinShownScenes = 4;

/// The carer's choices about the painted scenes (`GM_REDESIGN`): which are
/// favorites and which are hidden from the activities.
///
/// Only explicit choices live here; nothing is counted or inferred. Kept on
/// this device only, apart from the photo packs' own record
/// (`PackPreferences`), which is never read or changed here.
@immutable
class ScenePreferences {
  const new({
    this.favorites = const <String>{},
    this.hidden = const <String>{},
  });

  /// Null when any part of the record cannot be understood. It is all or
  /// nothing: guessing would show a scene the carer had hidden.
  static ScenePreferences? tryFromJson(Object? json) {
    if (json is! Map || json['v'] != schemaVersion) return null;
    final favorites = _ids(json['favorites']);
    final hidden = _ids(json['hidden']);
    if (favorites == null || hidden == null) return null;
    return ScenePreferences(favorites: favorites, hidden: hidden);
  }

  static const int schemaVersion = 1;
  static const String storageKey = 'moments_scene_preferences_v1';

  /// Scene ids marked as a favorite, also those that are hidden now: showing
  /// one again brings its heart back.
  final Set<String> favorites;
  final Set<String> hidden;

  bool isHidden(MomentsScene scene) => hidden.contains(scene.id);

  /// A hidden scene is not among the favorites while it is hidden.
  bool isFavorite(MomentsScene scene) =>
      favorites.contains(scene.id) && !isHidden(scene);

  ScenePreferences withFavorite(String id, {required bool favorite}) =>
      ScenePreferences(
        favorites: _toggled(favorites, id, include: favorite),
        hidden: hidden,
      );

  ScenePreferences withHidden(String id, {required bool hide}) =>
      ScenePreferences(
        favorites: favorites,
        hidden: _toggled(hidden, id, include: hide),
      );

  Map<String, Object> toJson() => {
    'v': schemaVersion,
    'favorites': favorites.toList()..sort(),
    'hidden': hidden.toList()..sort(),
  };

  static Set<String>? _ids(Object? value) {
    if (value is! List) return null;
    final ids = <String>{};
    for (final id in value) {
      if (id is! String || id.isEmpty) return null;
      ids.add(id);
    }
    return Set.unmodifiable(ids);
  }

  static Set<String> _toggled(
    Set<String> ids,
    String id, {
    required bool include,
  }) => Set.unmodifiable(
    include ? {...ids, id} : {...ids.where((other) => other != id)},
  );

  @override
  bool operator ==(Object other) =>
      other is ScenePreferences &&
      setEquals(other.favorites, favorites) &&
      setEquals(other.hidden, hidden);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(favorites),
    Object.hashAllUnordered(hidden),
  );
}

/// The scenes an activity may use, in catalogue order. Every place that
/// chooses a scene (Start, the scene list, Daily moment, the reminders) asks
/// this one function.
///
/// A scene is used when its pictures are in the app and it is not hidden.
/// Should that leave nothing, which the library does not allow but a changed
/// catalogue could, every painted scene is used rather than none.
List<MomentsScene> momentsUsableScenes(
  ScenePreferences preferences, {
  List<MomentsScene> scenes = momentsScenes,
}) {
  final ready = [
    for (final scene in scenes)
      if (scene.ready) scene,
  ];
  final shown = [
    for (final scene in ready)
      if (!preferences.isHidden(scene)) scene,
  ];
  return shown.isEmpty ? ready : shown;
}

/// Whether one more scene may be hidden.
bool momentsMayHideScene(
  ScenePreferences preferences, {
  List<MomentsScene> scenes = momentsScenes,
}) =>
    scenes.where((s) => s.ready && !preferences.isHidden(s)).length >
    momentsMinShownScenes;

/// What reading the saved record found.
@immutable
class ScenePreferencesLoad {
  const new(this.preferences, {this.readable = true});

  /// Empty when there is no record, or when it is not [readable].
  final ScenePreferences preferences;

  /// False when a record exists but cannot be read. It is then never written
  /// over; the carer can clear it in the library.
  final bool readable;
}

/// How a change to the choices ended.
enum ScenePreferencesChange {
  saved,

  /// Storage did not take it. It counts until the app is closed.
  unsaved,

  /// The saved record cannot be read. Nothing changed.
  failed,

  /// Hiding it would leave fewer than [momentsMinShownScenes].
  tooFewLeft,
}

/// Local-only persistence for [ScenePreferences]. Every change reads the
/// saved record first and changes run one after another, so two quick taps
/// both count and none undoes the other.
class ScenePreferencesStore {
  const new();

  /// Choices the device did not take, by the storage they belong to. They
  /// hold until the app closes, or until a later change is saved with them.
  static final Expando<ScenePreferences> _unsaved = Expando();

  Future<ScenePreferencesLoad> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final unsaved = _unsaved[prefs];
      if (unsaved != null) return ScenePreferencesLoad(unsaved);
      final raw = prefs.get(ScenePreferences.storageKey);
      if (raw == null) return const ScenePreferencesLoad(ScenePreferences());
      final parsed = raw is String
          ? ScenePreferences.tryFromJson(jsonDecode(raw))
          : null;
      if (parsed != null) return ScenePreferencesLoad(parsed);
    } on Object {
      // Damaged, or storage failed: reported below, never replaced.
    }
    return const ScenePreferencesLoad(ScenePreferences(), readable: false);
  }

  Future<ScenePreferencesChange> setFavorite(
    MomentsScene scene, {
    required bool favorite,
  }) => _change((now) => now.withFavorite(scene.id, favorite: favorite));

  Future<ScenePreferencesChange> setHidden(
    MomentsScene scene, {
    required bool hide,
  }) => _change((now) {
    if (hide && !now.isHidden(scene) && !momentsMayHideScene(now)) return null;
    return now.withHidden(scene.id, hide: hide);
  });

  /// Forgets every choice, also a record that cannot be read. Returns false
  /// when it could not be removed; it is then unchanged.
  Future<bool> clear() => changePrefsInOrder((prefs) async {
    if (!await prefs.remove(ScenePreferences.storageKey)) return false;
    _unsaved[prefs] = null;
    return true;
  });

  /// [change] returns the new choices, or null when they would leave too few.
  Future<ScenePreferencesChange> _change(
    ScenePreferences? Function(ScenePreferences now) change,
  ) async {
    // Until the record has been read.
    var outcome = ScenePreferencesChange.failed;
    final saved = await changePrefsInOrder((prefs) async {
      final now = await load();
      if (!now.readable) return false;
      final next = change(now.preferences);
      if (next == null) {
        outcome = ScenePreferencesChange.tooFewLeft;
        return false;
      }
      // Taken back below once the device has it.
      _unsaved[prefs] = next;
      outcome = ScenePreferencesChange.unsaved;
      final written = await prefs.setString(
        ScenePreferences.storageKey,
        jsonEncode(next.toJson()),
      );
      if (written) _unsaved[prefs] = null;
      return written;
    });
    return saved ? ScenePreferencesChange.saved : outcome;
  }
}
