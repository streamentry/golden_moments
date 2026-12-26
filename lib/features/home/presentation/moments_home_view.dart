import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/home/presentation/moments_home_picture.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The illustrated scene behind the player Home screen.
const momentsHomeScene = AssetImage('assets/images/moments/scene_home.jpg');

/// The player Home screen of the Moments redesign (`GM_REDESIGN`).
///
/// A full-bleed scene, a "For carers" chip at the top and a green sheet at
/// the bottom with the greeting, the title, one Start button and the two
/// activities. It only lays out the screen; `GentleHomePage` keeps the
/// behaviour and passes the actions in.
class MomentsHomeView extends StatelessWidget {
  const new({
    required this.onStart,
    required this.onPicturePairs,
    required this.onLookTogether,
    required this.onForCarers,
    super.key,
    this.now,
    this.todayRound,
    this.todayTitle,
    this.onContinue,
    this.onStartAgain,
    this.riseIn = false,
    this.scene = momentsHomeScene,
    this.pale = false,
  }) : assert(
         todayRound == null || (onContinue != null && onStartAgain != null),
         'An unfinished Today session needs Continue and Start again.',
       );

  final VoidCallback onStart;
  final VoidCallback onPicturePairs;
  final VoidCallback onLookTogether;
  final VoidCallback onForCarers;

  /// The 1-based round of an unfinished Today session; null when none is
  /// saved. Then Continue and Restart, in one row, replace Start.
  final int? todayRound;

  /// The name of the theme of the unfinished session's scene ("Music");
  /// "In the garden" when not given.
  final String Function(AppLocalizations)? todayTitle;
  final VoidCallback? onContinue;
  final VoidCallback? onStartAgain;

  /// The time used for the greeting; the clock when null (tests pass one).
  final DateTime? now;

  /// True when Home replaces the loading screen: the sheet then slides up
  /// over the scene (a plain fade with Reduce Motion). The scene itself is
  /// the same picture, fit and alignment as the loading screen, so it does
  /// not move.
  final bool riseIn;

  /// The picture behind Home: the first corner picture of the scene Start
  /// (or Continue) plays, so the session opens on what Home showed. The
  /// garden scene is the loading screen's picture; when [scene] differs and
  /// [riseIn] is set, [scene] fades in over it as Home appears. While Start
  /// plays a theme it is that theme's picture. Another [scene] later fades in
  /// over the one before.
  final ImageProvider scene;

  /// [scene] is pale at the top, unlike the painted scenes: it gets a second
  /// shade, so the status bar stays legible.
  final bool pale;

  @override
  Widget build(BuildContext context) {
    final highContrast = context.watch<HighContrastSetting?>()?.enabled;
    return Theme(
      data: gmBuildMomentsTheme(
        highContrast: highContrast ?? false,
        area: GmMomentsArea.player,
      ),
      child: Builder(builder: _buildScreen),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hour = (now ?? DateTime.now()).hour;
    final greeting = hour >= 5 && hour < 12
        ? l10n.momentsGreetingMorning
        : hour >= 12 && hour < 18
        ? l10n.momentsGreetingAfternoon
        : l10n.momentsGreetingEvening;

    final round = todayRound;
    final sheetChildren = <Widget>[
      Semantics(
        header: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MomentsCappedText(
              greeting,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              cap: gmMCapSmall,
            ),
            const SizedBox(height: gmMStackTight),
            MomentsCappedText(
              round == null
                  ? l10n.homeHeading
                  : (todayTitle ?? _gardenTitle)(l10n),
              style: theme.textTheme.displaySmall?.copyWith(
                color: scheme.onSurface,
              ),
              cap: gmMCapDisplay,
              wordRoom: _room(MediaQuery.sizeOf(context)),
            ),
          ],
        ),
      ),
      const SizedBox(height: gmMSheetInset),
      if (round == null)
        MomentsPrimaryButton(
          label: l10n.momentsStart,
          icon: GmMIcon.play,
          onTap: onStart,
        )
      else ...[
        _RoundDots(round: round),
        const SizedBox(height: gmMSheetInset),
        MomentsButtonRow(width: _room(MediaQuery.sizeOf(context)), [
          MomentsRowButton(
            main: true,
            label: l10n.momentsContinue,
            icon: GmMIcon.play,
            onTap: onContinue,
          ),
          MomentsRowButton(
            label: l10n.momentsRestart,
            icon: GmMIcon.restart,
            onTap: onStartAgain,
          ),
        ]),
      ],
      const SizedBox(height: gmMSheetInset),
      _activities(context),
    ];

    final form = MomentsFormFactor.from(context);
    final carers = MomentsChip(
      label: l10n.momentsForCarers,
      icon: GmMIcon.carer,
      onTap: onForCarers,
    );
    if (form.isLandscape) {
      return _landscape(context, sheetChildren, carers);
    }
    final sheet = MomentsSheet(children: sheetChildren);
    final sheetWidth = form.isTablet ? gmMTabletSheetWidth : gmMSheetMaxWidth;

    final page = Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // A soft shade under the status bar and the chip, then the
          // picture melts into the scene background behind the sheet.
          MomentsHomePicture(
            picture: _picture(context),
            over: const MomentsTopBlur(),
            fadeAlphas: gmMHomeFadeAlphas,
            coverStops: gmMHomeFadeStops,
            coverAlphas: gmMHomeFadeAlphas,
          ),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, viewport) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: viewport.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        // Just under the status bar, as in the hi-fi.
                        padding: const EdgeInsets.fromLTRB(
                          gmMBoxInset,
                          gmMStackTight,
                          gmMBoxInset,
                          gmMBoxInset,
                        ),
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: carers,
                        ),
                      ),
                      // The scene shows through until the sheet; on a tall
                      // screen the sheet stays at the bottom.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          gmMSheetMargin,
                          gmMSection,
                          gmMSheetMargin,
                          gmMSheetInset,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: sheetWidth),
                            child: _Rise(enabled: riseIn, child: sheet),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return MomentsStatusBar(overPicture: true, child: page);
  }

  /// One picture for both ways up, so turning an iPad does not fade it again.
  Widget _picture(BuildContext context) => _HomeScene(
    key: GlobalObjectKey(context),
    scene: scene,
    pale: pale,
    fadeIn: riseIn,
  );

  /// Picture pairs and Look together, two equal tiles in a row. Where a name
  /// would not fit, or the text is large, they stand one above the other.
  Widget _activities(BuildContext context) {
    final l10n = context.l10n;
    final tiles = [
      MomentsActivityTile(
        label: l10n.momentsPicturePairs,
        illustration: const MomentsPairsMark(),
        onTap: onPicturePairs,
      ),
      MomentsActivityTile(
        label: l10n.commonLookTogether,
        illustration: const MomentsLookTogetherMark(),
        onTap: onLookTogether,
      ),
    ];
    final names = [l10n.momentsPicturePairs, l10n.commonLookTogether];
    if (_fits(context, names, _room(MediaQuery.sizeOf(context)))) {
      return _tileRow(tiles);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gmMTileGap,
      children: tiles,
    );
  }

  /// Tiles of one height, their content at the top.
  static Widget _tileRow(List<Widget> tiles) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gmMTileGap,
      children: [for (final tile in tiles) Expanded(child: tile)],
    ),
  );

  /// The width the sheet's content gets on a screen of [size].
  static double _room(Size size) => MomentsFormFactor.of(size).isTablet
      ? MomentsFormFactor.sceneContentWidth(size)
      // The phone sheet has a margin of its own beside the inset.
      : math.min(size.width - 2 * gmMSheetMargin, gmMSheetMaxWidth) -
            2 * gmMSheetInset;

  /// Whether [names] can stand side by side: never at large text, and never
  /// when a word would break.
  static bool _fits(BuildContext context, List<String> names, double room) {
    final scaler = MediaQuery.textScalerOf(context);
    final style = Theme.of(context).textTheme.titleMedium;
    final fontSize = style?.fontSize ?? gmMCapLabel;
    if (scaler.scale(fontSize) / fontSize >= gmMStackTextScale) return false;
    final tile = (room - gmMTileGap) / 2 - 2 * gmMStack;
    return names.expand((name) => name.split(' ')).every((word) {
      final painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textScaler: scaler.clamp(maxScaleFactor: gmMCapLabel / fontSize),
        textDirection: Directionality.of(context),
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width <= tile;
    });
  }

  /// iPad on its side: the scene on one half, the sheet's content on the
  /// other half in a centred column, For carers at the top end.
  Widget _landscape(BuildContext context, List<Widget> content, Widget carers) {
    final scheme = Theme.of(context).colorScheme;
    final page = Scaffold(
      backgroundColor: scheme.surface,
      body: Row(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _picture(context),
                const MomentsTopBlur(),
                const MomentsTopShade(),
              ],
            ),
          ),
          Expanded(
            child: SafeArea(
              left: false,
              child: LayoutBuilder(
                builder: (context, viewport) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: viewport.maxHeight),
                    // The block is centred in the half; room is kept above
                    // and below in equal measure for the chip, which sits
                    // at the top end.
                    child: Stack(
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: viewport.maxHeight,
                          ),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: gmMSheetInset,
                                vertical: gmMBoxInset * 2 + gmTargetPrimary,
                              ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: gmMTabletSideColumn,
                                ),
                                child: _Rise(
                                  enabled: riseIn,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: content,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          top: 0,
                          end: 0,
                          child: Padding(
                            padding: const EdgeInsets.all(gmMBoxInset),
                            child: carers,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return MomentsStatusBar(overPicture: true, child: page);
  }
}

/// Three small dots and the words "Round 2 of 3": a filled dot is a round
/// finished or the one the person is on ("● ● ○"). The dots are
/// decoration; the words carry the meaning, so colour is never the only
/// signal.
class _RoundDots extends StatelessWidget {
  const new({required this.round});

  final int round;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const total = todayRoundCount;
    return Row(
      children: [
        MomentsRoundDots(current: round, total: total),
        const SizedBox(width: gmMStack),
        Flexible(
          child: MomentsCappedText(
            l10n.momentsRoundOf(round, total),
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            cap: gmMCapSmall,
          ),
        ),
      ],
    );
  }
}

/// Slides its child up from just below its place while it fades in, once,
/// when [enabled]. With Reduce Motion it only fades, instantly: no travel.
class _Rise extends StatefulWidget {
  const new({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<_Rise> createState() => _RiseState();
}

class _RiseState extends State<_Rise> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: gmMDurationTransition),
    value: widget.enabled ? 0 : 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.enabled || _controller.isCompleted || _controller.isAnimating) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _controller, curve: gmMCurve);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, gmMSheetRiseOffset),
          end: Offset.zero,
        ).animate(curve),
        child: widget.child,
      ),
    );
  }
}

String _gardenTitle(AppLocalizations l10n) => l10n.momentsThemeGarden;

/// The Home picture. When [fadeIn], it fades in once (instantly with Reduce
/// Motion): the first one over the garden of the loading screen, another one
/// over the one before. Otherwise it simply shows.
class _HomeScene extends StatefulWidget {
  const new({
    required this.scene,
    required this.pale,
    required this.fadeIn,
    super.key,
  });

  final ImageProvider scene;
  final bool pale;
  final bool fadeIn;

  @override
  State<_HomeScene> createState() => _HomeSceneState();
}

class _HomeSceneState extends State<_HomeScene> {
  /// What [_HomeScene.scene] fades in over.
  late Widget? _under = widget.scene == momentsHomeScene
      ? null
      : _picture(momentsHomeScene, pale: false);

  @override
  void didUpdateWidget(_HomeScene old) {
    super.didUpdateWidget(old);
    if (old.scene != widget.scene) {
      _under = _picture(old.scene, pale: old.pale);
    }
  }

  static Widget _picture(ImageProvider image, {required bool pale}) {
    final picture = MomentsSceneImage(
      key: ValueKey(image),
      image: image,
      alignment: Alignment.topCenter,
    );
    return pale
        ? Stack(
            fit: StackFit.expand,
            children: [
              picture,
              const Align(
                alignment: Alignment.topCenter,
                child: MomentsTopShade(),
              ),
            ],
          )
        : picture;
  }

  @override
  Widget build(BuildContext context) {
    final picture = _picture(widget.scene, pale: widget.pale);
    final under = _under;
    if (!widget.fadeIn || under == null) return picture;
    final instant = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        under,
        TweenAnimationBuilder<double>(
          key: ValueKey(widget.scene),
          tween: Tween(begin: instant ? 1 : 0, end: 1),
          duration: instant
              ? Duration.zero
              : const Duration(milliseconds: gmMDurationTransition),
          curve: gmMCurve,
          builder: (context, opacity, child) =>
              Opacity(opacity: opacity, child: child),
          child: picture,
        ),
      ],
    );
  }
}
