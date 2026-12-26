import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_old_days.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_photo_style.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_picture_rounds_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_scene_play_page.dart';
import 'package:golden_moments/features/wellbeing/data/moment_history.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The name of a picture style, as every screen gives it.
String momentsStyleName(AppLocalizations l10n, MomentsPictureStyle style) =>
    switch (style) {
      MomentsPictureStyle.photo => l10n.momentsPhotoStyle,
      MomentsPictureStyle.simple => l10n.momentsStyleSimple,
      MomentsPictureStyle.painted => l10n.momentsStylePainted,
      MomentsPictureStyle.oldDays => l10n.momentsStyleOldDays,
    };

/// The style in one word, where the styles stand side by side.
String momentsStyleShortName(
  AppLocalizations l10n,
  MomentsPictureStyle style,
) => switch (style) {
  MomentsPictureStyle.photo => l10n.momentsStylePhotoShort,
  MomentsPictureStyle.simple => l10n.momentsStyleSimpleShort,
  MomentsPictureStyle.painted => l10n.momentsStylePaintedShort,
  MomentsPictureStyle.oldDays => l10n.momentsStyleOldDaysShort,
};

/// One line on what the pictures of a style are like.
String momentsStyleLine(AppLocalizations l10n, MomentsPictureStyle style) =>
    switch (style) {
      MomentsPictureStyle.photo => l10n.momentsStylePhotoLine,
      MomentsPictureStyle.simple => l10n.momentsStyleSimpleLine,
      MomentsPictureStyle.painted => l10n.momentsStylePaintedLine,
      MomentsPictureStyle.oldDays => l10n.momentsStyleOldDaysLine,
    };

/// Picture pairs of one theme (`GM_REDESIGN`), one game of three rounds after
/// another until they stop. A game has pictures of one style only: single
/// pictures ([MomentsPictureRoundsPage]), or a painted scene of the theme,
/// another one each time. Pictures at the end changes the style for this
/// game and leaves the carer's choice as it is.
///
/// A theme of The old days has things of one region in a game; with a mix the
/// next game has the other one.
class MomentsThemeGamePage extends StatefulWidget {
  const new({
    required this.pictures,
    super.key,
    this.style,
    this.region,
    this.lastSceneId,
    this.onThemes,
    this.onDone,
    this.historyStore = const MomentHistoryStore(),
    this.lastGameStore = const LastGameStore(),
    this.clock = DateTime.now,
  });

  /// The theme and what it can offer.
  final MomentsThemePictures pictures;

  /// The style to start with; the theme's first when null or when it is no
  /// longer offered.
  final MomentsPictureStyle? style;

  /// The region the first game of The old days has, unless an unfinished
  /// board has the other one; null for whichever is next.
  final MomentsOldDaysRegion? region;

  /// The painted scene played last time: the first one now is another.
  final String? lastSceneId;

  /// Themes at the end; the page underneath when null.
  final VoidCallback? onThemes;

  /// Opened from the carer area: Done at the end returns there.
  final VoidCallback? onDone;

  /// Where a finished game is recorded as a day of Picture pairs.
  final MomentHistoryStore historyStore;
  final LastGameStore lastGameStore;
  final DateTime Function() clock;

  @override
  State<MomentsThemeGamePage> createState() => _MomentsThemeGamePageState();
}

class _MomentsThemeGamePageState extends State<MomentsThemeGamePage> {
  late MomentsPictureStyle _style =
      widget.pictures.styles.contains(widget.style)
      ? widget.style!
      : widget.pictures.styles.first;

  /// Each new game of pages is a new page, not the old one reused.
  int _game = 0;

  /// The painted scene now; null for the other styles and until it is picked.
  MomentsScene? _scene;

  /// Where the things on the board come from; null for the other styles and
  /// until it is picked.
  MomentsOldDaysRegion? _region;

  // The keys of the boards saved by earlier versions: never change them.
  String get _sessionKey => switch (_style) {
    MomentsPictureStyle.photo => 'photo-style-${widget.pictures.theme.id}',
    MomentsPictureStyle.oldDays => widget.pictures.theme.id,
    _ => 'simple-${widget.pictures.theme.id}',
  };

  @override
  void initState() {
    super.initState();
    if (_style == MomentsPictureStyle.oldDays) unawaited(_pickRegion());
    if (_style == MomentsPictureStyle.painted) unawaited(_pickScene());
  }

  Future<void> _pickRegion() async {
    final region = await nextOldDaysRegion(
      widget.pictures.places,
      theme: widget.pictures.theme,
      sessionKey: _sessionKey,
      picked: widget.region,
    );
    if (mounted) setState(() => _region = region);
  }

  /// Play again: the pictures of the next region. The page stays the same, so
  /// [_region] is only where it began.
  Future<List<ActivityPicture>> _nextOldDays() async =>
      widget.pictures.pictures(
        MomentsPictureStyle.oldDays,
        region: await nextOldDaysRegion(widget.pictures.places),
      );

  /// A scene of the theme, not the last one and not the one an unfinished
  /// Start is waiting in, as long as there is another.
  Future<void> _pickScene() async {
    final today = await const TodayProgressStore().load();
    if (!mounted) return;
    setState(
      () => _scene = pickMomentsScene(
        interests: const [],
        scenes: widget.pictures.scenes,
        lastSceneId: _scene?.id ?? widget.lastSceneId,
        avoid: {if (today != null && today.unfinished) ?today.sceneId},
      ),
    );
  }

  Future<void> _playAnotherScene() async {
    await _pickScene();
    if (mounted) setState(() => _game++);
  }

  Future<void> _choosePictures() async {
    final style = await Navigator.of(context).push(
      MomentsPlayerRoute<MomentsPictureStyle>(
        builder: (_) => MomentsWhichPicturesPage(
          pictures: widget.pictures,
          justPlayed: _style,
        ),
      ),
    );
    if (style == null || !mounted) return;
    if (style == MomentsPictureStyle.painted) await _pickScene();
    if (!mounted) return;
    setState(() {
      _style = style;
      _game++;
    });
  }

  void _played() {
    final theme = widget.pictures.theme;
    unawaited(
      widget.lastGameStore.save(
        MomentsLastGame.theme(
          theme.id,
          _style,
          sceneId: _style == MomentsPictureStyle.painted ? _scene?.id : null,
        ),
      ),
    );
  }

  void _themes() => switch (widget.onThemes) {
    final open? => open(),
    null => Navigator.of(context).pop(),
  };

  @override
  Widget build(BuildContext context) {
    final theme = widget.pictures.theme;
    final onPictures = widget.pictures.styles.length < 2
        ? null
        : () => unawaited(_choosePictures());
    if (_style == MomentsPictureStyle.painted) {
      final scene = _scene;
      if (scene == null) {
        return momentsInPlayerTheme(
          context,
          const Scaffold(body: SizedBox.shrink()),
        );
      }
      return MomentsScenePlayPage(
        key: ValueKey('painted-$_game-${scene.id}'),
        scene: scene,
        activity: MomentsThemeActivity.picturePairs,
        historyStore: widget.historyStore,
        clock: widget.clock,
        onRoundPlayed: _played,
        onPlayAgain: () => unawaited(_playAnotherScene()),
        onThemes: _themes,
        onPictures: onPictures,
        onDone: widget.onDone,
      );
    }
    final photo = _style == MomentsPictureStyle.photo;
    final oldDays = _style == MomentsPictureStyle.oldDays;
    if (oldDays && _region == null) {
      return momentsInPlayerTheme(
        context,
        const Scaffold(body: SizedBox.shrink()),
      );
    }
    return MomentsPictureRoundsPage(
      key: ValueKey('${_style.name}-$_game'),
      pictures: widget.pictures.pictures(_style, region: _region),
      // A board left by an earlier version may have pictures that are in
      // another theme now.
      earlierPictures: photo
          ? [
              for (final pictures in momentsPhotoStylePictures.values)
                ...pictures,
            ]
          : oldDays
          ? const []
          : ActivityPicture.samples,
      theme: theme,
      ideas: theme.pictureIdeas,
      sessionKey: _sessionKey,
      nextPictures: oldDays ? _nextOldDays : null,
      historyStore: widget.historyStore,
      clock: widget.clock,
      onRoundPlayed: _played,
      onThemes: _themes,
      onPictures: onPictures,
      onDone: widget.onDone,
    );
  }
}

/// "Which pictures?" (`GM_REDESIGN`), from the end of a round: the same theme
/// again in one of the styles that are on. Pops with the one chosen.
class MomentsWhichPicturesPage extends StatelessWidget {
  const new({required this.pictures, required this.justPlayed, super.key});

  final MomentsThemePictures pictures;
  final MomentsPictureStyle justPlayed;

  @override
  Widget build(BuildContext context) => momentsInPlayerTheme(
    context,
    Builder(
      builder: (context) {
        final l10n = context.l10n;
        final theme = Theme.of(context);
        return MomentsChooserPage(
          exit: MomentsExitButton(
            label: l10n.commonBack,
            icon: GmMIcon.arrowLeft,
            onTap: () => Navigator.of(context).pop(),
          ),
          name: pictures.theme.name(l10n),
          columnWidth: gmMSheetMaxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gmMStack,
            children: [
              Semantics(
                header: true,
                child: MomentsCappedText(
                  l10n.momentsWhichPictures,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                  cap: gmMCapDisplay,
                ),
              ),
              for (final style in pictures.styles)
                MomentsPhotosTile(
                  key: ValueKey('style-${style.name}'),
                  name: momentsStyleName(l10n, style),
                  detail: style == justPlayed
                      ? l10n.momentsJustPlayed
                      : momentsStyleLine(l10n, style),
                  image: pictures.cover(style),
                  onTap: () => Navigator.of(context).pop(style),
                ),
            ],
          ),
        );
      },
    ),
  );
}
