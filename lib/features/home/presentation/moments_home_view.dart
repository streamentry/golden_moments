import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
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
    this.onContinue,
    this.onStartAgain,
    this.riseIn = false,
  }) : assert(
         todayRound == null || (onContinue != null && onStartAgain != null),
         'An unfinished Today session needs Continue and Start again.',
       );

  final VoidCallback onStart;
  final VoidCallback onPicturePairs;
  final VoidCallback onLookTogether;
  final VoidCallback onForCarers;

  /// The 1-based round of an unfinished Today session; null when none is
  /// saved. Then Continue replaces Start and Start today again is offered.
  final int? todayRound;
  final VoidCallback? onContinue;
  final VoidCallback? onStartAgain;

  /// The time used for the greeting; the clock when null (tests pass one).
  final DateTime? now;

  /// True when Home replaces the loading screen: the sheet then slides up
  /// over the scene (a plain fade with Reduce Motion). The scene itself is
  /// the same picture, fit and alignment as the loading screen, so it does
  /// not move.
  final bool riseIn;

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
              round == null ? l10n.homeHeading : l10n.momentsThemeGarden,
              style: theme.textTheme.displaySmall?.copyWith(
                color: scheme.onSurface,
              ),
              cap: gmMCapDisplay,
            ),
          ],
        ),
      ),
      const SizedBox(height: gmMSheetInset),
      if (round == null)
        MomentsPrimaryButton(label: l10n.momentsStart, onTap: onStart)
      else ...[
        _RoundDots(round: round),
        const SizedBox(height: gmMSheetInset),
        MomentsPrimaryButton(label: l10n.momentsContinue, onTap: onContinue),
        const SizedBox(height: gmMBoxInset),
        MomentsOutlineButton(
          label: l10n.momentsStartTodayAgain,
          onTap: onStartAgain,
        ),
      ],
      const SizedBox(height: gmMSheetInset),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: MomentsActivityTile(
              label: l10n.momentsPicturePairs,
              illustration: const _PairsMark(),
              onTap: onPicturePairs,
            ),
          ),
          const SizedBox(width: gmMTileGap),
          Expanded(
            child: MomentsActivityTile(
              label: l10n.commonLookTogether,
              illustration: const _LookTogetherMark(),
              onTap: onLookTogether,
            ),
          ),
        ],
      ),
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

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const MomentsSceneImage(
            image: momentsHomeScene,
            alignment: Alignment.topCenter,
          ),
          // A soft shade under the status bar and the chip.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [
                  scheme.surfaceContainerLowest.withValues(
                    alpha: gmMSceneShadeOpacity,
                  ),
                  scheme.surfaceContainerLowest.withValues(alpha: 0),
                ],
              ),
            ),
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
  }

  /// iPad on its side: the scene on one half, the sheet's content on the
  /// other half in a centred column, For carers at the top end.
  Widget _landscape(BuildContext context, List<Widget> content, Widget carers) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: Row(
        children: [
          const Expanded(
            child: MomentsSceneImage(
              image: momentsHomeScene,
              alignment: Alignment.topCenter,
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
  }
}

/// Two face-up picture cards: the pairs activity at a glance.
class _PairsMark extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MiniCard(icon: GmMIcon.photo),
        SizedBox(width: gmMStackTight),
        _MiniCard(icon: GmMIcon.photo),
      ],
    );
  }
}

/// One wide picture card with an eye: looking at a picture together.
class _LookTogetherMark extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return const _MiniCard(icon: GmMIcon.eye, wide: true);
  }
}

class _MiniCard extends StatelessWidget {
  const new({required this.icon, this.wide = false});

  final GmMIcon icon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: wide ? gmMBadgeSize * 3 : gmMBadgeSize * 1.4,
      height: gmMBadgeSize * 1.75,
      decoration: BoxDecoration(
        color: gmMPlayerTextSecondary,
        borderRadius: BorderRadius.circular(gmMStackTight),
      ),
      alignment: Alignment.center,
      child: MomentsIcon(icon, color: scheme.surfaceContainerHighest),
    );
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
        ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < total; i++) ...[
                if (i > 0) const SizedBox(width: gmMStackTight),
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < round ? scheme.primary : null,
                    border: Border.all(
                      color: i < round
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                      width: gmMStrokeControl,
                    ),
                  ),
                  child: const SizedBox.square(dimension: gmMStack),
                ),
              ],
            ],
          ),
        ),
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
