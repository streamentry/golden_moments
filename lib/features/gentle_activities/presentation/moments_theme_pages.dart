import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:golden_moments/features/gentle_activities/data/family_album.dart';
import 'package:golden_moments/features/gentle_activities/data/family_photo_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_daily.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_first_run_store.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_themes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/data/scene_preferences.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_daily_moment_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_family_photos_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_list_view.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_play_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_theme_pictures_page.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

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

/// How many other themes come before the family photos in Picture pairs.
const _themesBeforePhotos = 3;

/// "Choose a theme" (Picture pairs) and "Choose pictures" (Look together,
/// `GM_REDESIGN`): the themes four at a time, in an order that never changes
/// from one visit to the next. The themes the carer said they enjoy come
/// first (first run or carer area › Their interests).
///
/// Picture pairs has the styles that are on above the themes, when there is
/// more than one: a tap shows the themes of that style in the same place and
/// keeps it as the style shown first (carer area › Picture styles), so Start
/// follows. The old days has four themes of its own.
///
/// Look together opens a theme in the style shown first, or in the next one it
/// has pictures in, and has The old days as one card.
///
/// The family photos are one of the cards when there are enough and they are
/// not turned off. The last card opens every painted scene one by one, the
/// favorites first: among the painted themes, or in Look together while
/// Painted is on.
class MomentsThemePickerPage extends StatefulWidget {
  const new({
    required this.activity,
    super.key,
    this.store = const MomentsFirstRunStore(),
    this.scenePreferencesStore = const ScenePreferencesStore(),
    this.stylesStore = const PictureStylesStore(),
    this.lastGameStore = const LastGameStore(),
    this.onDone,
    this.photoDirectory = appFamilyPhotoDirectory,
    this.historyStore = const MomentHistoryStore(),
    this.clock = DateTime.now,
  });

  final MomentsThemeActivity activity;
  final MomentsFirstRunStore store;

  /// Which scenes the carer has hidden; they are not offered.
  final ScenePreferencesStore scenePreferencesStore;
  final PictureStylesStore stylesStore;
  final LastGameStore lastGameStore;

  /// Opened from the carer area: what "Done" at the end does.
  final VoidCallback? onDone;

  /// Where the family photos are.
  final Future<Directory> Function() photoDirectory;

  /// Where a finished board, or the day's pictures, is recorded.
  final MomentHistoryStore historyStore;
  final DateTime Function() clock;

  @override
  State<MomentsThemePickerPage> createState() => _MomentsThemePickerPageState();
}

/// What the page offers, read together so no card appears late and moves
/// another.
typedef _Offer = ({
  MomentsAvailablePictures available,
  ScenePreferences scenes,
  List<String> interests,

  /// None when there are too few or they are turned off.
  List<FamilyPhoto> photos,
  MomentsLastGame? last,

  /// The first of the day's pictures; only Look together offers them.
  ImageProvider? today,
});

class _MomentsThemePickerPageState extends State<MomentsThemePickerPage> {
  _Offer? _offer;

  /// The style chosen here, until the page is left: kept also when the device
  /// did not save it.
  MomentsPictureStyle? _chosen;

  bool get _pairs => widget.activity == MomentsThemeActivity.picturePairs;

  DailyMomentStore get _daily => DailyMomentStore(
    scenePreferences: widget.scenePreferencesStore,
    styles: widget.stylesStore,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Empty also when they cannot be opened (the carer area says so).
  Future<List<FamilyPhoto>> _readPhotos() async {
    try {
      return await shownFamilyPhotos(await widget.photoDirectory());
    } on Object {
      return const [];
    }
  }

  Future<void> _load() async {
    final available = await MomentsAvailablePictures.load(
      stylesStore: widget.stylesStore,
      scenePreferencesStore: widget.scenePreferencesStore,
    );
    final photos = available.styles.familyPhotos
        ? await _readPhotos()
        : const <FamilyPhoto>[];
    final offer = (
      available: available,
      scenes: (await widget.scenePreferencesStore.load()).preferences,
      interests: await widget.store.loadInterests(),
      photos: photos.length < (_pairs ? 2 : 1) ? const <FamilyPhoto>[] : photos,
      last: _pairs ? await widget.lastGameStore.load() : null,
      today: _pairs
          ? null
          : (await _daily.pictures(widget.clock())).firstOrNull?.image,
    );
    if (mounted) setState(() => _offer = offer);
  }

  /// What was played or hidden there may change what is offered here.
  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MomentsPlayerRoute<void>(builder: (_) => page));
    if (mounted) await _load();
  }

  /// The style whose themes are shown in Picture pairs.
  MomentsPictureStyle _style(_Offer offer) {
    final styles = offer.available.styles;
    final chosen = _chosen;
    return chosen != null && styles.isOn(chosen)
        ? chosen
        : styles.enabled.first;
  }

  void _chooseStyle(MomentsPictureStyle style) {
    setState(() => _chosen = style);
    unawaited(widget.stylesStore.change((now) => now.withFirst({style})));
  }

  void _openTheme(
    MomentsThemePictures pictures, {
    MomentsPictureStyle? style,
  }) => unawaited(
    _open(
      _pairs
          ? MomentsThemeGamePage(
              pictures: pictures,
              style: style,
              lastSceneId: _offer?.last?.sceneId,
              historyStore: widget.historyStore,
              lastGameStore: widget.lastGameStore,
              clock: widget.clock,
              onDone: widget.onDone,
            )
          : MomentsThemePicturesPage(
              pictures: pictures,
              historyStore: widget.historyStore,
              clock: widget.clock,
              onDone: widget.onDone,
            ),
    ),
  );

  void _openToday() => unawaited(
    _open(
      MomentsDailyMomentPage(
        dailyStore: _daily,
        historyStore: widget.historyStore,
        clock: widget.clock,
        onDone: widget.onDone,
      ),
    ),
  );

  void _openScenes() => unawaited(
    _open(
      MomentsScenesPage(
        activity: widget.activity,
        scenePreferencesStore: widget.scenePreferencesStore,
        historyStore: widget.historyStore,
        lastGameStore: widget.lastGameStore,
        interests: _offer?.interests ?? const [],
        clock: widget.clock,
        onDone: widget.onDone,
      ),
    ),
  );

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

  void _openPhotos(List<FamilyPhoto> photos) {
    final l10n = context.l10n;
    unawaited(
      _open(
        _pairs
            ? GentleGamePage(
                pictures: _boardPhotos(l10n, photos),
                sessionKey: 'family',
                familyPhotos: true,
                ideas: [(l10n) => l10n.momentsIdeaLike],
                onDone: widget.onDone,
                onBoardComplete: () {
                  unawaited(
                    widget.lastGameStore.save(
                      const MomentsLastGame.familyPhotos(),
                    ),
                  );
                  unawaited(
                    widget.historyStore.markDone(
                      widget.clock(),
                      activity: MomentActivity.picturePairs,
                    ),
                  );
                },
                refreshPictures: () async =>
                    _boardPhotos(l10n, await _readPhotos()),
              )
            : MomentsFamilyPhotosView(
                directory: widget.photoDirectory,
                onDone: widget.onDone,
              ),
      ),
    );
  }

  MomentsChooserItem _themeItem(
    MomentsThemePictures pictures,
    MomentsPictureStyle style,
  ) => MomentsChooserItem(
    id: pictures.theme.id,
    label: pictures.theme.name(context.l10n),
    image: pictures.cover(style),
    wholePicture: style == MomentsPictureStyle.simple,
    onTap: () => _openTheme(pictures, style: style),
  );

  /// The cards of Picture pairs in [style], or of Look together when null.
  List<MomentsChooserItem> _items(_Offer offer, MomentsPictureStyle? style) {
    final l10n = context.l10n;
    final available = offer.available;
    final oldDays = [
      for (final pictures in available.oldDaysThemes)
        _themeItem(pictures, MomentsPictureStyle.oldDays),
    ];
    if (style == MomentsPictureStyle.oldDays) return oldDays;
    final themes = [
      for (final pictures in available.themes(offer.interests))
        if (style == null || pictures.styles.contains(style)) pictures,
    ];
    final painted = [
      if (style == null || style == MomentsPictureStyle.painted)
        for (final theme in themes)
          if (theme.styles.contains(MomentsPictureStyle.painted))
            ...theme.scenes,
    ];
    final together = switch (available.oldDaysTogether) {
      final pictures? when style == null && themes.isNotEmpty => _themeItem(
        pictures,
        MomentsPictureStyle.oldDays,
      ),
      _ => null,
    };
    final oldDaysFirst =
        available.styles.enabled.first == MomentsPictureStyle.oldDays;
    final items = [
      if (oldDaysFirst) ?together,
      if (style == null && themes.isEmpty) ...oldDays,
      for (final pictures in themes)
        _themeItem(pictures, style ?? pictures.styles.first),
      if (!oldDaysFirst) ?together,
      if (painted.isNotEmpty)
        MomentsChooserItem(
          id: 'painted-scenes',
          label: l10n.momentsPaintedScenes,
          image: painted
              .firstWhere(offer.scenes.isFavorite, orElse: () => painted.last)
              .full,
          onTap: _openScenes,
        ),
    ];
    if (offer.photos.isNotEmpty) {
      // Their place is fixed; a theme they enjoy still comes before them in
      // Picture pairs.
      final before = _pairs
          ? themes
                .where(
                  (t) =>
                      offer.interests.contains(t.theme.id) ||
                      momentsThemes.take(_themesBeforePhotos).contains(t.theme),
                )
                .length
          : 0;
      items.insert(
        before,
        MomentsChooserItem(
          id: 'family',
          label: l10n.momentsFamilyPhotos,
          image: FileImage(offer.photos.first.file),
          onTap: () => _openPhotos(offer.photos),
        ),
      );
    }
    return items;
  }

  /// The last game, while its pictures are still among those offered; a theme
  /// whose style was turned off opens in the next one.
  MomentsChooserTile? _playAgain(_Offer offer) {
    final l10n = context.l10n;
    final last = offer.last;
    if (last == null) return null;
    if (last.isFamilyPhotos) {
      if (offer.photos.isEmpty) return null;
      return MomentsChooserTile(
        name: l10n.commonPlayAgain,
        detail: l10n.momentsFamilyPhotos,
        image: FileImage(offer.photos.first.file),
        onTap: () => _openPhotos(offer.photos),
      );
    }
    for (final pictures in [
      ...offer.available.themes(),
      ...offer.available.oldDaysThemes,
    ]) {
      if (pictures.theme.id != last.themeId) continue;
      final style = pictures.styles.contains(last.style)
          ? last.style!
          : pictures.styles.first;
      return MomentsChooserTile(
        name: l10n.commonPlayAgain,
        detail: pictures.theme.name(l10n),
        image: pictures.cover(style),
        onTap: () => _openTheme(pictures, style: style),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final offer = _offer;
    final style = offer == null || !_pairs ? null : _style(offer);
    // Always in the same order, whichever is shown first.
    final styles = [
      if (offer != null && _pairs)
        for (final style in MomentsPictureStyle.values)
          if (offer.available.styles.isOn(style))
            MomentsChooserStyle(
              id: style.name,
              label: momentsStyleShortName(l10n, style),
              items: _items(offer, style),
              onTap: () => _chooseStyle(style),
            ),
    ];
    final fromCarer = widget.onDone != null;
    return momentsInPlayerTheme(
      context,
      MomentsChooserView(
        activity: widget.activity,
        exit: MomentsExitButton(
          label: fromCarer ? l10n.momentsCarerArea : l10n.momentsHome,
          icon: fromCarer ? GmMIcon.carer : GmMIcon.home,
          // Home is not always the screen underneath: a reminder's pictures
          // open this page too.
          onTap:
              widget.onDone ??
              () => Navigator.of(context).popUntil((route) => route.isFirst),
        ),
        items: offer == null
            ? const []
            : styles.where((s) => s.id == style?.name).firstOrNull?.items ??
                  _items(offer, null),
        styles: styles,
        style: style?.name,
        playAgain: offer == null ? null : _playAgain(offer),
        today: switch (offer?.today) {
          null => null,
          final image => MomentsChooserTile(
            name: l10n.momentsTodaysPictures,
            detail: l10n.momentsNewEveryDay,
            image: image,
            onTap: _openToday,
          ),
        },
      ),
    );
  }
}

/// Start on Home while Painted is off: Picture pairs of a random theme, one
/// they enjoy when there are any and not the last one played, in the style
/// shown first. Themes at the end opens the chooser, as it does after any
/// other game.
class MomentsStartThemePage extends StatefulWidget {
  const new({super.key, this.random});

  /// Replaceable in tests, so the pick is predictable.
  final Random? random;

  @override
  State<MomentsStartThemePage> createState() => _MomentsStartThemePageState();
}

class _MomentsStartThemePageState extends State<MomentsStartThemePage> {
  MomentsThemePictures? _pictures;

  @override
  void initState() {
    super.initState();
    unawaited(_pick());
  }

  Future<void> _pick() async {
    final available = await MomentsAvailablePictures.load();
    final interests = await const MomentsFirstRunStore().loadInterests();
    final last = await const LastGameStore().load();
    final themes = available.startThemes();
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
    if (!mounted) return;
    setState(
      () => _pictures = pool[(widget.random ?? Random()).nextInt(pool.length)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pictures = _pictures;
    if (pictures == null) {
      return momentsInPlayerTheme(
        context,
        const Scaffold(body: SizedBox.shrink()),
      );
    }
    return MomentsThemeGamePage(
      pictures: pictures,
      onThemes: () => Navigator.of(context).pushReplacement(
        MomentsPlayerRoute<void>(
          builder: (_) => const MomentsThemePickerPage(
            activity: MomentsThemeActivity.picturePairs,
          ),
        ),
      ),
    );
  }
}

/// Every painted scene one by one, the carer's favorites first; a scene opens
/// Picture pairs or Look together of that scene, in three rounds.
class MomentsScenesPage extends StatefulWidget {
  const new({
    required this.activity,
    super.key,
    this.interests = const [],
    this.scenePreferencesStore = const ScenePreferencesStore(),
    this.historyStore = const MomentHistoryStore(),
    this.lastGameStore = const LastGameStore(),
    this.clock = DateTime.now,
    this.onDone,
  });

  final MomentsThemeActivity activity;

  /// Their themes come first, as among the themes.
  final List<String> interests;
  final ScenePreferencesStore scenePreferencesStore;
  final MomentHistoryStore historyStore;
  final LastGameStore lastGameStore;
  final DateTime Function() clock;
  final VoidCallback? onDone;

  @override
  State<MomentsScenesPage> createState() => _MomentsScenesPageState();
}

class _MomentsScenesPageState extends State<MomentsScenesPage> {
  /// Null until read, so a hidden scene never shows for a moment.
  ScenePreferences? _choices;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final saved = await widget.scenePreferencesStore.load();
    if (mounted) setState(() => _choices = saved.preferences);
  }

  void _play(MomentsScene scene) {
    Navigator.of(context).push(
      MomentsPlayerRoute<void>(
        builder: (_) => MomentsScenePlayPage(
          scene: scene,
          activity: widget.activity,
          historyStore: widget.historyStore,
          clock: widget.clock,
          onDone: widget.onDone,
          onRoundPlayed: () => widget.lastGameStore.save(
            MomentsLastGame.theme(
              scene.themeId,
              MomentsPictureStyle.painted,
              sceneId: scene.id,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final choices = _choices;
    final scenes = choices == null
        ? const <MomentsScene>[]
        : momentsUsableScenes(choices);
    List<MomentsScene> of(MomentsTheme theme) => [
      for (final scene in scenes)
        if (scene.themeId == theme.id) scene,
    ];
    return momentsInPlayerTheme(
      context,
      MomentsSceneListView(
        activity: widget.activity,
        themes: [
          // A theme with every scene hidden has nothing to offer.
          for (final theme in momentsThemesInterestsFirst(
            momentsThemes,
            widget.interests,
          ))
            if (of(theme).isNotEmpty) theme,
        ],
        scenesOf: of,
        favorites: [
          for (final scene in scenes)
            if (choices!.isFavorite(scene)) scene,
        ],
        onBack: () => Navigator.of(context).pop(),
        onChoose: _play,
      ),
    );
  }
}
