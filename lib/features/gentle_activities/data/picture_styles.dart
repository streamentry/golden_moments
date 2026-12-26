import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:golden_moments/features/gentle_activities/data/gentle_session.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_rounds.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/shared/utils/prefs_order.dart';
import 'package:material_ui/material_ui.dart' show AssetImage;
import 'package:shared_preferences/shared_preferences.dart';

/// How the pictures of a theme are made (`GM_REDESIGN`), in the order they
/// are offered until a carer says otherwise. The names are saved: never
/// rename one, and add a new one at the end.
///
/// The first three show the same themes; [oldDays] has themes of its own
/// ([momentsOldDaysThemes]).
enum MomentsPictureStyle { photo, simple, painted, oldDays }

/// Which picture styles the activities use and which comes first, and whether
/// the family photos are among the pictures (carer area › Picture styles).
///
/// At least one style is always on. A style that is off keeps its place, and
/// nothing of it is deleted.
@immutable
class MomentsPictureStyles {
  const new({
    this.order = MomentsPictureStyle.values,
    this.off = const {},
    this.familyPhotos = true,
    this.chosen = false,
    this.places = MomentsOldDaysPlaces.mix,
  });

  /// What a saved record says. A part that cannot be understood takes its
  /// usual value; a record with every style off has them all on.
  factory fromJson(Object? json) {
    if (json is! Map) return const MomentsPictureStyles();
    List<MomentsPictureStyle> styles(Object? names) => [
      if (names is List)
        for (final name in names.toSet())
          for (final style in MomentsPictureStyle.values)
            if (style.name == name) style,
    ];
    final order = styles(json['order']);
    final off = styles(json['off']).toSet();
    // A build without The old days could only turn off the other three. All
    // three off is not a choice it offered.
    final broken = off.containsAll([
      for (final style in MomentsPictureStyle.values)
        if (style != MomentsPictureStyle.oldDays ||
            order.contains(MomentsPictureStyle.oldDays))
          style,
    ]);
    final all = [
      ...order,
      for (final style in MomentsPictureStyle.values)
        if (!order.contains(style)) style,
    ];
    return MomentsPictureStyles(
      order: all,
      off: broken ? const {} : off,
      familyPhotos: json['family'] != false,
      // Records of earlier builds do not say; an order other than the usual
      // one can only come from a choice.
      chosen:
          json['chosen'] == true ||
          !listEquals(all, MomentsPictureStyle.values),
      places: MomentsOldDaysPlaces.values.firstWhere(
        (places) => places.name == json['places'],
        orElse: () => MomentsOldDaysPlaces.mix,
      ),
    );
  }

  /// Every style once, the first to be offered first.
  final List<MomentsPictureStyle> order;
  final Set<MomentsPictureStyle> off;

  /// Whether the family photos are offered in the activities.
  final bool familyPhotos;

  /// Whether somebody said which style comes first (first run or Show first).
  /// The order alone cannot tell: Photo-style first is also the usual order.
  final bool chosen;

  /// Where the things in the pictures of The old days come from.
  final MomentsOldDaysPlaces places;

  MomentsPictureStyles _with({
    List<MomentsPictureStyle>? order,
    Set<MomentsPictureStyle>? off,
    bool? familyPhotos,
    bool? chosen,
    MomentsOldDaysPlaces? places,
  }) => MomentsPictureStyles(
    order: order ?? this.order,
    off: off ?? this.off,
    familyPhotos: familyPhotos ?? this.familyPhotos,
    chosen: chosen ?? this.chosen,
    places: places ?? this.places,
  );

  /// The styles in use, the one to show first at the front. Never empty.
  List<MomentsPictureStyle> get enabled => [
    for (final style in order)
      if (!off.contains(style)) style,
  ];

  bool isOn(MomentsPictureStyle style) => !off.contains(style);

  /// Whether Start opens Picture pairs of a theme rather than a painted
  /// session: Painted is off, or another style was chosen to come first.
  /// Today's pictures and the reminder show single pictures then.
  bool get startPlaysTheme =>
      !isOn(MomentsPictureStyle.painted) ||
      (chosen && enabled.first != MomentsPictureStyle.painted);

  /// Whether [style] may be turned off: the last one on may not.
  bool mayTurnOff(MomentsPictureStyle style) =>
      isOn(style) && enabled.length > 1;

  MomentsPictureStyles withStyle(
    MomentsPictureStyle style, {
    required bool on,
  }) {
    if (!on && !mayTurnOff(style)) return this;
    return _with(
      off: on
          ? {
              for (final other in off)
                if (other != style) other,
            }
          : {...off, style},
    );
  }

  /// [first] at the front in their usual order, the others after them as they
  /// were. Turns nothing on or off. Naming none is not a choice.
  MomentsPictureStyles withFirst(Set<MomentsPictureStyle> first) => _with(
    order: [
      for (final style in MomentsPictureStyle.values)
        if (first.contains(style)) style,
      for (final style in order)
        if (!first.contains(style)) style,
    ],
    chosen: chosen || first.isNotEmpty,
  );

  MomentsPictureStyles withFamilyPhotos({required bool on}) =>
      _with(familyPhotos: on);

  MomentsPictureStyles withPlaces(MomentsOldDaysPlaces places) =>
      _with(places: places);

  /// The usual order and no choice of what comes first; the rest stays.
  MomentsPictureStyles withUsualOrder() =>
      _with(order: MomentsPictureStyle.values, chosen: false);

  Map<String, Object> toJson() => {
    'v': 1,
    'order': [for (final style in order) style.name],
    'off': [for (final style in off) style.name]..sort(),
    'family': familyPhotos,
    'chosen': chosen,
    'places': places.name,
  };

  @override
  bool operator ==(Object other) =>
      other is MomentsPictureStyles &&
      listEquals(other.order, order) &&
      setEquals(other.off, off) &&
      other.familyPhotos == familyPhotos &&
      other.chosen == chosen &&
      other.places == places;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(order),
    Object.hashAllUnordered(off),
    familyPhotos,
    chosen,
    places,
  );
}

/// Keeps [MomentsPictureStyles] on this device only, under its own key.
/// Reading and writing never throw.
class PictureStylesStore {
  const new();

  static const storageKey = 'moments_picture_styles_v1';

  /// What was last read or saved in this run of the app, so a screen starts
  /// with it. Home reads the store when it opens.
  static MomentsPictureStyles lastKnown = const MomentsPictureStyles();

  Future<MomentsPictureStyles> load() async {
    try {
      return lastKnown = _read(await SharedPreferences.getInstance());
    } on Object {
      return const MomentsPictureStyles();
    }
  }

  /// Changes what is saved by [change]. Returns false when the device did not
  /// take it.
  Future<bool> change(
    MomentsPictureStyles Function(MomentsPictureStyles now) change,
  ) => changePrefsInOrder((prefs) async {
    final next = change(_read(prefs));
    final saved = await prefs.setString(storageKey, jsonEncode(next.toJson()));
    if (saved) lastKnown = next;
    return saved;
  });

  static MomentsPictureStyles _read(SharedPreferences prefs) {
    final raw = prefs.get(storageKey);
    if (raw is! String) return const MomentsPictureStyles();
    try {
      return MomentsPictureStyles.fromJson(jsonDecode(raw));
    } on FormatException {
      return const MomentsPictureStyles();
    }
  }
}

/// The pictures of [theme] in each style that is on: what the choosers and
/// the round's end can offer. [scenes] are the painted scenes the carer has
/// not hidden.
class MomentsThemePictures {
  new(this.theme, MomentsPictureStyles styles, Iterable<MomentsScene> scenes)
    : places = styles.places,
      scenes = [
        for (final scene in scenes)
          if (scene.ready && scene.themeId == theme.id) scene,
      ] {
    this.styles = [
      for (final style in styles.enabled)
        if (switch (style) {
          MomentsPictureStyle.photo => theme.photoStylePictures.isNotEmpty,
          MomentsPictureStyle.simple => theme.pictures.isNotEmpty,
          MomentsPictureStyle.painted => this.scenes.isNotEmpty,
          MomentsPictureStyle.oldDays => theme.oldDaysPictures != null,
        })
          style,
    ];
  }

  final MomentsTheme theme;

  /// Which regions The old days shows.
  final MomentsOldDaysPlaces places;

  /// The theme's painted scenes that may be shown.
  final List<MomentsScene> scenes;

  /// The styles it has pictures in, the preferred one first. Empty when the
  /// theme has nothing to offer.
  late final List<MomentsPictureStyle> styles;

  /// The single pictures of [style]; none for painted, which has whole
  /// scenes. The old days gives those of one [region], the one on its card
  /// when null.
  List<ActivityPicture> pictures(
    MomentsPictureStyle style, {
    MomentsOldDaysRegion? region,
  }) => switch (style) {
    MomentsPictureStyle.photo => theme.photoStylePictures,
    MomentsPictureStyle.simple => theme.pictures,
    MomentsPictureStyle.painted => const [],
    MomentsPictureStyle.oldDays =>
      theme.oldDaysPictures?[region ?? _cardRegion] ?? const [],
  };

  MomentsOldDaysRegion get _cardRegion => places == MomentsOldDaysPlaces.mix
      ? theme.oldDaysCover
      : places.after(null);

  /// The picture that stands for the theme in [style].
  AssetImage cover(MomentsPictureStyle style) =>
      style == MomentsPictureStyle.painted
      ? scenes.first.full
      : AssetImage(pictures(style).first.asset!);
}

/// Every picture the activities may use now: the styles that are on and the
/// painted scenes the carer has not hidden.
class MomentsAvailablePictures {
  const new(this.styles, this.scenes);

  static Future<MomentsAvailablePictures> load({
    PictureStylesStore stylesStore = const PictureStylesStore(),
    ScenePreferencesStore scenePreferencesStore = const ScenePreferencesStore(),
  }) async => MomentsAvailablePictures(
    await stylesStore.load(),
    momentsUsableScenes((await scenePreferencesStore.load()).preferences),
  );

  final MomentsPictureStyles styles;
  final List<MomentsScene> scenes;

  bool get painted => styles.isOn(MomentsPictureStyle.painted);

  /// The themes of The old days while it is on, always in the same order.
  List<MomentsThemePictures> get oldDaysThemes => [
    if (styles.isOn(MomentsPictureStyle.oldDays))
      for (final theme in momentsOldDaysThemes)
        MomentsThemePictures(theme, styles, scenes),
  ];

  /// The old days as one card; null while it is off.
  MomentsThemePictures? get oldDaysTogether =>
      styles.isOn(MomentsPictureStyle.oldDays)
      ? MomentsThemePictures(momentsOldDaysTogether, styles, scenes)
      : null;

  /// The themes of the other styles with something to show, those of
  /// [interests] first and otherwise always in the same order.
  List<MomentsThemePictures> themes([List<String> interests = const []]) => [
    for (final theme in momentsThemesInterestsFirst(momentsThemes, interests))
      if (MomentsThemePictures(theme, styles, scenes) case final pictures
          when pictures.styles.isNotEmpty)
        pictures,
  ];

  /// The themes Start, Today's pictures and the reminder take their pictures
  /// from while [MomentsPictureStyles.startPlaysTheme]: those that have the
  /// chosen style. With Painted off every theme counts, each in the first
  /// style it has. The old days is among them only when it comes first, and
  /// then alone.
  List<MomentsThemePictures> startThemes() {
    if (styles.enabled.first == MomentsPictureStyle.oldDays) {
      return oldDaysThemes;
    }
    final all = themes();
    if (!painted) return all;
    final chosen = [
      for (final pictures in all)
        if (pictures.styles.first == styles.enabled.first) pictures,
    ];
    return chosen.isEmpty ? all : chosen;
  }
}

/// Remembers the region of the last game with pictures of The old days, on
/// this device only, so that with a mix the next game has the other one.
/// Reading and writing never throw.
class OldDaysRegionStore {
  const new();

  static const storageKey = 'moments_old_days_region_v1';

  Future<MomentsOldDaysRegion?> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).get(storageKey);
      for (final region in MomentsOldDaysRegion.values) {
        if (region.name == saved) return region;
      }
    } on Object {
      // As if there had been no game yet.
    }
    return null;
  }

  Future<bool> save(MomentsOldDaysRegion region) =>
      changePrefsInOrder((prefs) => prefs.setString(storageKey, region.name));
}

/// The region of the next game of [theme]: the one an unfinished board saved
/// under [sessionKey], in either round, has while it may still be shown,
/// otherwise [picked] or, without it, the one [places] gives after the last
/// game.
Future<MomentsOldDaysRegion> upcomingOldDaysRegion(
  MomentsOldDaysPlaces places, {
  MomentsTheme? theme,
  String? sessionKey,
  MomentsOldDaysRegion? picked,
  GentleSessionStore sessionStore = const GentleSessionStore(),
  OldDaysRegionStore store = const OldDaysRegionStore(),
}) async {
  final saved = sessionKey == null
      ? null
      : await sessionStore.load(sessionKey) ??
            await sessionStore.load(momentsSecondRoundKey(sessionKey));
  if (saved != null && saved.cards.isNotEmpty) {
    for (final MapEntry(:key, value: pictures)
        in (theme?.oldDaysPictures ?? const {}).entries) {
      final mayShow =
          places == MomentsOldDaysPlaces.mix || places.after(null) == key;
      final ids = {for (final picture in pictures) picture.id};
      if (mayShow && saved.cards.every(ids.contains)) return key;
    }
  }
  return picked ?? places.after(await store.load());
}

/// [upcomingOldDaysRegion] for a game that opens now: it is remembered as the
/// last one.
Future<MomentsOldDaysRegion> nextOldDaysRegion(
  MomentsOldDaysPlaces places, {
  MomentsTheme? theme,
  String? sessionKey,
  MomentsOldDaysRegion? picked,
  GentleSessionStore sessionStore = const GentleSessionStore(),
  OldDaysRegionStore store = const OldDaysRegionStore(),
}) async {
  final region = await upcomingOldDaysRegion(
    places,
    theme: theme,
    sessionKey: sessionKey,
    picked: picked,
    sessionStore: sessionStore,
    store: store,
  );
  await store.save(region);
  return region;
}

/// The last game of Picture pairs that was played: a theme and its style, or
/// the family photos.
@immutable
class MomentsLastGame {
  const new theme(
    String this.themeId,
    MomentsPictureStyle this.style, {
    this.sceneId,
  });

  const new familyPhotos() : themeId = null, style = null, sceneId = null;

  /// Null for anything that is not a well-formed record.
  static MomentsLastGame? fromJson(Object? json) {
    if (json is! Map || json['v'] != 1) return null;
    if (json['family'] == true) return const MomentsLastGame.familyPhotos();
    final theme = json['theme'];
    final scene = json['scene'];
    for (final style in MomentsPictureStyle.values) {
      if (theme is String && style.name == json['style']) {
        return MomentsLastGame.theme(
          theme,
          style,
          sceneId: scene is String ? scene : null,
        );
      }
    }
    return null;
  }

  /// Null for the family photos, as is [style].
  final String? themeId;
  final MomentsPictureStyle? style;

  /// The painted scene it was, so the next one is another.
  final String? sceneId;

  bool get isFamilyPhotos => themeId == null;

  Map<String, Object> toJson() => {
    'v': 1,
    if (isFamilyPhotos) 'family': true,
    'theme': ?themeId,
    'style': ?style?.name,
    'scene': ?sceneId,
  };
}

/// Keeps [MomentsLastGame] on this device, for Play again among the themes.
class LastGameStore {
  const new();

  static const storageKey = 'moments_last_game_v1';

  Future<MomentsLastGame?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.get(storageKey);
      return raw is String ? MomentsLastGame.fromJson(jsonDecode(raw)) : null;
    } on Object {
      return null;
    }
  }

  Future<bool> save(MomentsLastGame game) => changePrefsInOrder(
    (prefs) => prefs.setString(storageKey, jsonEncode(game.toJson())),
  );
}
