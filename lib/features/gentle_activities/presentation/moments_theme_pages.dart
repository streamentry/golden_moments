import 'dart:async';
import 'dart:io';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/family_album.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_daily.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_daily_moment_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_family_photos_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_play_page.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The player theme for a pushed Moments screen, following high contrast.
Widget _inPlayerTheme(BuildContext context, Widget child) {
  final highContrast = context.watch<HighContrastSetting?>()?.enabled;
  return Theme(
    data: gmBuildMomentsTheme(
      highContrast: highContrast ?? false,
      area: GmMomentsArea.player,
    ),
    child: child,
  );
}

/// What a tapped reminder opens (`GM_REDESIGN`): the day's three pictures, with
/// Home as the way out. Themes at the end opens the list of Look together.
class MomentsReminderPictures extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MomentsDailyMomentPage(
    onThemes: () => Navigator.of(context).push(
      MomentsPlayerRoute<void>(
        builder: (_) => const MomentsThemePickerPage(
          activity: MomentsThemeActivity.lookTogether,
        ),
      ),
    ),
  );
}

/// "Choose a scene" for [activity] (`GM_REDESIGN`): every theme with its
/// six scenes in one list; a scene opens Picture pairs or Look together of
/// that scene, in three rounds. Look together ("Choose pictures") has Today's
/// pictures first, then the family photos; Picture pairs has the family photos
/// first when there are two or more.
///
/// The themes the carer said they enjoy come first (first run or carer area ›
/// Their interests), then the rest in the usual order.
class MomentsThemePickerPage extends StatefulWidget {
  const new({
    required this.activity,
    super.key,
    this.store = const MomentsFirstRunStore(),
    this.scenePreferencesStore = const ScenePreferencesStore(),
    this.scenesOf = momentsScenesOf,
    this.onDone,
    this.photoDirectory = appFamilyPhotoDirectory,
    this.historyStore = const MomentHistoryStore(),
    this.clock = DateTime.now,
  });

  /// Where a finished board of simple pictures, or the day's pictures, is
  /// recorded.
  final MomentHistoryStore historyStore;
  final DateTime Function() clock;

  /// Where the family photos are.
  final Future<Directory> Function() photoDirectory;
  final MomentsThemeActivity activity;
  final MomentsFirstRunStore store;

  /// Opened from the carer area: what "Done" at the end does.
  final VoidCallback? onDone;

  /// Which scenes the carer has hidden; they are not in the list.
  final ScenePreferencesStore scenePreferencesStore;

  /// The scenes of a theme; replaceable in tests.
  final List<MomentsScene> Function(MomentsTheme) scenesOf;

  @override
  State<MomentsThemePickerPage> createState() => _MomentsThemePickerPageState();
}

class _MomentsThemePickerPageState extends State<MomentsThemePickerPage> {
  /// Starts from what Home already read, so the first frame is in order.
  List<String> _interests = MomentsFirstRunStore.lastKnownInterests;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    unawaited(_loadPhotos());
  }

  /// Empty until read, when there are none to show and when they cannot be
  /// opened (the carer area says so).
  List<FamilyPhoto> _photos = const [];

  Future<List<FamilyPhoto>> _readPhotos() async {
    try {
      return await shownFamilyPhotos(await widget.photoDirectory());
    } on Object {
      return const [];
    }
  }

  Future<void> _loadPhotos() async {
    final photos = await _readPhotos();
    if (mounted) setState(() => _photos = photos);
  }

  Future<void> _openPhotos() async {
    await Navigator.of(context).push(
      MomentsPlayerRoute<void>(
        builder: (_) => MomentsFamilyPhotosView(
          directory: widget.photoDirectory,
          onDone: widget.onDone,
        ),
      ),
    );
    // Some may have been hidden there.
    if (mounted) await _loadPhotos();
  }

  /// Null until read, so a hidden scene never shows for a moment.
  ScenePreferences? _choices;

  /// The first of the day's pictures; only Look together offers them.
  MomentsScene? _today;

  Future<void> _load() async {
    final saved = await widget.store.loadInterests();
    final choices = await widget.scenePreferencesStore.load();
    final today = widget.activity == MomentsThemeActivity.lookTogether
        ? await DailyMomentStore(scenePreferences: widget.scenePreferencesStore)
              .peek(widget.clock())
        : const <MomentsScene>[];
    if (!mounted) return;
    setState(() {
      _today = today.firstOrNull;
      _interests = saved;
      _choices = choices.preferences;
    });
  }

  List<MomentsScene> _shown(MomentsTheme theme) => [
    for (final scene in widget.scenesOf(theme))
      if (!(_choices?.isHidden(scene) ?? false)) scene,
  ];

  void _openToday() => Navigator.of(context).push(
    MomentsPlayerRoute<void>(
      builder: (_) => MomentsDailyMomentPage(
        dailyStore: DailyMomentStore(
          scenePreferences: widget.scenePreferencesStore,
        ),
        historyStore: widget.historyStore,
        clock: widget.clock,
        onDone: widget.onDone,
      ),
    ),
  );

  void _choose(BuildContext context, MomentsScene scene) {
    Navigator.of(context).push(
      MomentsPlayerRoute<void>(
        builder: (_) => MomentsScenePlayPage(
          scene: scene,
          activity: widget.activity,
          onDone: widget.onDone,
        ),
      ),
    );
  }

  /// A finished board counts as a day of Picture pairs, as a scene does.
  void _recordPairs() => unawaited(
    widget.historyStore.markDone(
      widget.clock(),
      activity: MomentActivity.picturePairs,
    ),
  );

  /// One style of a theme, one board after another until they stop.
  /// [sessionKey] keeps each style's unfinished board apart.
  void _openPairs(
    MomentsTheme theme,
    List<ActivityPicture> pictures,
    String sessionKey,
  ) {
    Navigator.of(context).push(
      MomentsPlayerRoute<void>(
        builder: (_) => GentleGamePage(
          pictures: pictures,
          theme: theme,
          sessionKey: sessionKey,
          onBoardComplete: _recordPairs,
        ),
      ),
    );
  }

  /// The family photos as pictures of a board: only their number goes along,
  /// never what the carer wrote about them.
  static List<ActivityPicture> _boardPhotos(
    AppLocalizations l10n,
    List<FamilyPhoto> photos,
  ) => [
    for (final photo in photos)
      ActivityPicture(
        id: photo.id,
        label: l10n.photosFamilyPhotoNumber(photo.number),
        path: photo.file.path,
      ),
  ];

  Future<void> _openPhotoPairs() async {
    final l10n = context.l10n;
    await Navigator.of(context).push(
      MomentsPlayerRoute<void>(
        builder: (_) => GentleGamePage(
          pictures: _boardPhotos(l10n, _photos),
          sessionKey: 'family',
          familyPhotos: true,
          ideas: [(l10n) => l10n.momentsIdeaLike],
          onBoardComplete: _recordPairs,
          refreshPictures: () async => _boardPhotos(l10n, await _readPhotos()),
        ),
      ),
    );
    if (mounted) await _loadPhotos();
  }

  @override
  Widget build(BuildContext context) {
    final pairs = widget.activity == MomentsThemeActivity.picturePairs;
    return _inPlayerTheme(
      context,
      MomentsSceneListView(
        activity: widget.activity,
        themes: _choices == null
            ? const []
            : [
                // A theme with every scene hidden has nothing to offer.
                for (final theme in momentsThemesInterestsFirst(
                  momentsThemes,
                  _interests,
                ))
                  if (_shown(theme).isNotEmpty) theme,
              ],
        scenesOf: _shown,
        favorites: [
          for (final theme in momentsThemes)
            for (final scene in _shown(theme))
              if (scene.ready && (_choices?.isFavorite(scene) ?? false)) scene,
        ],
        todaysPictures: switch (_today) {
          null => null,
          final scene => MomentsTodayTile(
            name: context.l10n.momentsTodaysPictures,
            detail: context.l10n.momentsNewEveryDay,
            image: scene.corner1,
            onTap: _openToday,
          ),
        },
        familyPhotos: _choices == null || _photos.length < (pairs ? 2 : 1)
            ? null
            : MomentsPhotosTile(
                name: context.l10n.momentsFamilyPhotos,
                detail: context.l10n.momentsPhotoCount(_photos.length),
                image: FileImage(_photos.first.file),
                onTap: () =>
                    unawaited(pairs ? _openPhotoPairs() : _openPhotos()),
              ),
        fromCarer: widget.onDone != null,
        // Home is not always the screen underneath: a reminder's pictures
        // open this list too.
        onBack:
            widget.onDone ??
            () => Navigator.of(context).popUntil((route) => route.isFirst),
        onChoose: (scene) => _choose(context, scene),
        onSimplePictures: pairs
            ? (theme) => _openPairs(theme, theme.pictures, 'simple-${theme.id}')
            : null,
        onPhotoStyle: pairs
            ? (theme) => _openPairs(
                theme,
                theme.photoStylePictures,
                'photo-style-${theme.id}',
              )
            : null,
      ),
    );
  }
}
