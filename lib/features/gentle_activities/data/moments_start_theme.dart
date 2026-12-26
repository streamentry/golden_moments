import 'dart:math';

import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:material_ui/material_ui.dart';

/// What Start opens while [MomentsPictureStyles.startPlaysTheme]: Picture
/// pairs of one theme, picked ahead so that Home can show its picture.
@immutable
class MomentsStartTheme {
  const new _(this.pictures, this.region, this._pickedFor);

  final MomentsThemePictures pictures;

  /// Where the things in the pictures come from; null unless the theme is one
  /// of The old days.
  final MomentsOldDaysRegion? region;

  /// The choices it was picked for.
  final String _pickedFor;

  /// The style the theme opens in.
  MomentsPictureStyle get style => pictures.styles.first;

  /// The picture behind Home; null for a painted scene, which has its own.
  AssetImage? get homePicture =>
      momentsHomePicture(pictures.theme.id, style, region);

  /// Whether it still is what [styles] asks for.
  bool fits(MomentsPictureStyles styles) =>
      _pickedFor.startsWith('${_choices(styles)}|');

  /// A random theme, one they enjoy when there are any and not the last one
  /// played, in the first style it has.
  ///
  /// [now] stays until it was played or another style, region or interest was
  /// chosen, so Home does not change its picture on every visit.
  static Future<MomentsStartTheme> pick({
    MomentsStartTheme? now,
    Random? random,
  }) async {
    final available = await MomentsAvailablePictures.load();
    final interests = await const MomentsFirstRunStore().loadInterests();
    final last = await const LastGameStore().load();
    final themes = available.startThemes();
    final pickedFor = '${_choices(available.styles)}|${interests.join(',')}';
    if (now != null &&
        now._pickedFor == pickedFor &&
        now.pictures.theme.id != last?.themeId) {
      for (final pictures in themes) {
        // Taken afresh: a scene may have been hidden meanwhile.
        if (pictures.theme.id == now.pictures.theme.id) {
          return MomentsStartTheme._(
            pictures,
            await _regionOf(pictures, now.region),
            pickedFor,
          );
        }
      }
    }
    final enjoyed = [
      for (final pictures in themes)
        if (pictures.theme.enjoyedBy(interests)) pictures,
    ];
    final from = enjoyed.isEmpty ? themes : enjoyed;
    final others = [
      for (final pictures in from)
        if (pictures.theme.id != last?.themeId) pictures,
    ];
    final pool = others.isEmpty ? from : others;
    final pictures = pool[(random ?? Random()).nextInt(pool.length)];
    return MomentsStartTheme._(
      pictures,
      await _regionOf(pictures, null),
      pickedFor,
    );
  }

  /// An unfinished board decides, as it does when the game opens.
  static Future<MomentsOldDaysRegion?> _regionOf(
    MomentsThemePictures pictures,
    MomentsOldDaysRegion? now,
  ) async => pictures.styles.first != MomentsPictureStyle.oldDays
      ? null
      : await upcomingOldDaysRegion(
          pictures.places,
          theme: pictures.theme,
          sessionKey: pictures.theme.id,
          picked: now,
        );

  static String _choices(MomentsPictureStyles styles) => [
    for (final style in styles.enabled) style.name,
    if (styles.enabled.first == MomentsPictureStyle.oldDays) styles.places.name,
  ].join(',');
}

/// The picture behind Home for the theme [themeId] in [style]; for The old
/// days the one of [region]. AI-generated, not photographs
/// (`docs/home-image-sources.json`). Null when there is none.
AssetImage? momentsHomePicture(
  String themeId,
  MomentsPictureStyle style, [
  MomentsOldDaysRegion? region,
]) {
  final name = switch (style) {
    MomentsPictureStyle.photo when _photo.contains(themeId) => 'photo-$themeId',
    MomentsPictureStyle.simple when _simple.contains(themeId) =>
      'simple-$themeId',
    MomentsPictureStyle.oldDays
        when _oldDays.contains(themeId) && region != null =>
      '${themeId.replaceFirst('old-days-', 'old-')}-'
          '${region == MomentsOldDaysRegion.europe ? 'eu' : 'asia'}',
    _ => null,
  };
  return name == null ? null : AssetImage('assets/images/home/$name.webp');
}

const _photo = {'animals', 'travel', 'kitchen', 'garden', 'seaside'};
const _simple = <String>{..._photo, 'music', 'homelife', 'work'};
const _oldDays = {
  'old-days-home',
  'old-days-travel',
  'old-days-streets',
  'old-days-music',
};
