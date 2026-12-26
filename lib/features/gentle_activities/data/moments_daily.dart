import 'dart:convert';

import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/utils/prefs_order.dart';
import 'package:material_ui/material_ui.dart' show AssetImage;
import 'package:shared_preferences/shared_preferences.dart';

/// How many pictures a Daily moment has.
const momentsDailyCount = 3;

/// The place of scene [id] in the order of [day]: a fixed number made from
/// the date and the id (FNV-1a, 32 bit), the same on every device and in
/// every version of the app. Never change it: the reminders already planned
/// name pictures by it.
int momentsDailyOrder(DateTime day, String id) {
  var hash = 0x811c9dc5;
  for (final unit in '${MomentHistoryStore.dayKey(day)}|$id'.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash;
}

/// The scenes of the Daily moment on [day]: of [usable], the three with the
/// smallest order number that day. Hiding one scene therefore changes only
/// that one, and the reminders can name the pictures of a day to come.
///
/// [avoid] is the scene of an unfinished Today session, so the two
/// activities do not show the same picture; it is used only when too few
/// others are left.
List<MomentsScene> momentsDailyScenes(
  DateTime day,
  List<MomentsScene> usable, {
  String? avoid,
}) {
  final order = [...usable]
    ..sort((a, b) {
      if ((a.id == avoid) != (b.id == avoid)) return a.id == avoid ? 1 : -1;
      final byDay = momentsDailyOrder(
        day,
        a.id,
      ).compareTo(momentsDailyOrder(day, b.id));
      return byDay != 0 ? byDay : a.id.compareTo(b.id);
    });
  return order.take(momentsDailyCount).toList();
}

/// The conversation idea of each of the day's [scenes], from its own theme.
/// The scene's place in its theme picks which one, so an idea is not always
/// the theme's first, and two scenes of one theme never share one.
List<String Function(AppLocalizations)> momentsDailyIdeas(
  List<MomentsScene> scenes,
) {
  final used = <String Function(AppLocalizations)>{};
  return [
    for (final scene in scenes)
      () {
        final ideas = scene.theme.ideas;
        final first = momentsScenesOf(scene.theme).indexOf(scene);
        final idea = [
          for (var i = 0; i < ideas.length; i++)
            ideas[(first + i) % ideas.length],
        ].firstWhere((idea) => !used.contains(idea), orElse: () => ideas.first);
        used.add(idea);
        return idea;
      }(),
  ];
}

/// One of the day's three pictures as it is shown and named.
class MomentsDayPicture {
  const new({required this.image, required this.name, required this.idea});

  final AssetImage image;
  final String Function(AppLocalizations) name;
  final String Function(AppLocalizations) idea;
}

/// The day's [scenes] as pictures: the first corner of each, with its name.
List<MomentsDayPicture> momentsDaySceneList(List<MomentsScene> scenes) {
  final ideas = momentsDailyIdeas(scenes);
  return [
    for (final (i, scene) in scenes.indexed)
      MomentsDayPicture(image: scene.corner1, name: scene.name, idea: ideas[i]),
  ];
}

/// The three pictures of [day] while Start plays a theme
/// ([MomentsPictureStyles.startPlaysTheme]): single pictures of the style
/// each theme shows first, from three themes, by the same fixed order of
/// the day as the scenes ([momentsDailyOrder]). Nothing has to be saved for
/// them, and the reminders can name those of a day to come.
List<MomentsDayPicture> momentsDaySinglePictures(
  DateTime day,
  MomentsAvailablePictures available,
) {
  final all = [
    for (final pictures in available.startThemes())
      if (pictures.styles.first case final style)
        for (final picture in pictures.pictures(
          style,
          region: available.styles.places.on(day),
        ))
          (
            order: momentsDailyOrder(day, '${style.name}-${picture.id}'),
            theme: pictures.theme,
            picture: picture,
          ),
  ]..sort((a, b) => a.order.compareTo(b.order));
  final themes = <String>{};
  final ids = <String>{};
  return [
    for (final (:theme, :picture, order: _) in all)
      if (themes.length < momentsDailyCount &&
          !ids.contains(picture.id) &&
          themes.add(theme.id) &&
          ids.add(picture.id))
        MomentsDayPicture(
          image: AssetImage(picture.asset!),
          name: picture.localizedLabel,
          idea: theme.pictureIdeas[themes.length % theme.pictureIdeas.length],
        ),
  ];
}

/// Keeps the three scenes of the day, so opening Daily moment again shows
/// the same ones even after a Today session or a hidden scene.
///
/// The record is only a cache of [momentsDailyScenes]: one that cannot be
/// read, or is from another day, is worked out again.
class DailyMomentStore {
  const new({
    this.scenePreferences = const ScenePreferencesStore(),
    this.today = const TodayProgressStore(),
    this.styles = const PictureStylesStore(),
  });

  final ScenePreferencesStore scenePreferences;
  final TodayProgressStore today;
  final PictureStylesStore styles;

  static const storageKey = 'moments_daily_scenes_v1';

  /// The pictures of [day] as Today's pictures shows them. With [keep] the
  /// painted ones stay the same for the rest of the day.
  Future<List<MomentsDayPicture>> pictures(
    DateTime day, {
    bool keep = false,
  }) async {
    final available = await MomentsAvailablePictures.load(
      stylesStore: styles,
      scenePreferencesStore: scenePreferences,
    );
    return available.styles.startPlaysTheme
        ? momentsDaySinglePictures(day, available)
        : momentsDaySceneList(await (keep ? open(day) : peek(day)));
  }

  /// The three scenes of [day], without saving anything.
  Future<List<MomentsScene>> peek(DateTime day) async {
    final usable = momentsUsableScenes(
      (await scenePreferences.load()).preferences,
    );
    final session = await today.load();
    final fresh = momentsDailyScenes(
      day,
      usable,
      avoid: session != null && session.unfinished ? session.sceneId : null,
    );
    final saved = await _saved(day);
    if (saved == null) return fresh;
    // A scene hidden since then is replaced in its place by the next one of
    // the day; the other two stay.
    final kept = {
      for (final scene in usable)
        if (saved.contains(scene.id)) scene.id: scene,
    };
    final next = [
      ...fresh,
      ...momentsDailyScenes(day, [
        for (final scene in usable)
          if (!saved.contains(scene.id) && !fresh.contains(scene)) scene,
      ]),
    ].where((scene) => !kept.containsKey(scene.id)).toList();
    final scenes = <MomentsScene>[];
    for (final id in saved) {
      if (kept[id] case final scene?) {
        scenes.add(scene);
      } else if (next.isNotEmpty) {
        scenes.add(next.removeAt(0));
      }
    }
    return scenes;
  }

  /// The three scenes of [day], kept for the rest of the day.
  Future<List<MomentsScene>> open(DateTime day) async {
    final scenes = await peek(day);
    await changePrefsInOrder(
      (prefs) => prefs.setString(
        storageKey,
        jsonEncode({
          'v': 1,
          'day': MomentHistoryStore.dayKey(day),
          'scenes': [for (final scene in scenes) scene.id],
        }),
      ),
    );
    return scenes;
  }

  Future<List<String>?> _saved(DateTime day) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(storageKey);
      if (raw == null) return null;
      final json = jsonDecode(raw);
      if (json is! Map ||
          json['v'] != 1 ||
          json['day'] != MomentHistoryStore.dayKey(day)) {
        return null;
      }
      final ids = json['scenes'];
      if (ids is! List || ids.length != momentsDailyCount) return null;
      final names = ids.whereType<String>().toSet();
      return names.length == momentsDailyCount ? names.toList() : null;
    } on Object {
      return null;
    }
  }
}
