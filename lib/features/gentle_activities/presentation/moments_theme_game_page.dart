import 'dart:async';

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_photo_style.dart';
import 'package:golden_moments/features/gentle_activities/data/moments_scenes.dart';
import 'package:golden_moments/features/gentle_activities/data/picture_styles.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/features/gentle_activities/presentation/gentle_game_page.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_chooser_page.dart';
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
    };

/// One line on what the pictures of a style are like.
String momentsStyleLine(AppLocalizations l10n, MomentsPictureStyle style) =>
    switch (style) {
      MomentsPictureStyle.photo => l10n.momentsStylePhotoLine,
      MomentsPictureStyle.simple => l10n.momentsStyleSimpleLine,
      MomentsPictureStyle.painted => l10n.momentsStylePaintedLine,
    };

/// Picture pairs of one theme (`GM_REDESIGN`), one round after another until
/// they stop. A round has pictures of one style only: a board of simple or
/// photo-style pictures, or a painted scene of the theme in its three rounds,
/// another scene each time. Pictures at the end changes the style for this
/// game and leaves the carer's choice as it is.
class MomentsThemeGamePage extends StatefulWidget {
  const new({
    required this.pictures,
    super.key,
    this.style,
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

  /// The painted scene played last time: the first one now is another.
  final String? lastSceneId;

  /// Themes at the end; the page underneath when null.
  final VoidCallback? onThemes;

  /// Opened from the carer area: Done at the end returns there.
  final VoidCallback? onDone;

  /// Where a finished board is recorded as a day of Picture pairs.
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

  @override
  void initState() {
    super.initState();
    if (_style == MomentsPictureStyle.painted) unawaited(_pickScene());
  }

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

  void _boardPlayed() {
    _played();
    unawaited(
      widget.historyStore.markDone(
        widget.clock(),
        activity: MomentActivity.picturePairs,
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
    return GentleGamePage(
      key: ValueKey('${_style.name}-$_game'),
      pictures: widget.pictures.pictures(_style),
      // A board left by an earlier version may have pictures that are in
      // another theme now.
      earlierPictures: photo
          ? [
              for (final pictures in momentsPhotoStylePictures.values)
                ...pictures,
            ]
          : ActivityPicture.samples,
      theme: theme,
      ideas: theme.pictureIdeas,
      // The keys of the boards saved by earlier versions: never change them.
      sessionKey: photo ? 'photo-style-${theme.id}' : 'simple-${theme.id}',
      onBoardComplete: _boardPlayed,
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
