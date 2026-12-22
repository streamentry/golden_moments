import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/models/activity_picture.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The Moments "Look together" screen (`GM_REDESIGN`): one bundled drawing
/// at a time with a conversation idea, Previous and Next.
///
/// Next on the last picture opens the end of the theme in the same screen:
/// the theme's cover scene, "That’s all the garden pictures." and three ways
/// on. No score and no count of what was seen. The caller wraps it in the
/// player theme and owns the navigation.
class MomentsLookView extends StatefulWidget {
  const new({
    required this.themeName,
    required this.themeShortName,
    required this.themeScene,
    required this.pictures,
    required this.onBack,
    required this.onChooseAnother,
    required this.onGoHome,
    super.key,
    this.showIdeas = true,
    this.ideas,
  }) : assert(pictures.length > 0, 'Look together needs a picture to show.');

  final String themeName;

  /// The short lower-case theme name ("garden") for the end title.
  final String themeShortName;

  /// The theme's cover, the hero of the end screen.
  final ImageProvider themeScene;
  final List<ActivityPicture> pictures;

  /// The theme's conversation ideas, each `Ask: “…”`; generic ones when null.
  final List<String>? ideas;
  final VoidCallback onBack;
  final VoidCallback onChooseAnother;
  final VoidCallback onGoHome;

  /// False when a carer turned conversation ideas off.
  final bool showIdeas;

  @override
  State<MomentsLookView> createState() => _MomentsLookViewState();
}

class _MomentsLookViewState extends State<MomentsLookView> {
  int _index = 0;
  bool _ended = false;
  bool _ideaOpen = true;

  void _next() {
    setState(() {
      if (_index + 1 >= widget.pictures.length) {
        _ended = true;
      } else {
        _index++;
      }
    });
  }

  void _previous() {
    if (_index == 0) return;
    setState(() => _index--);
  }

  void _lookAgain() {
    setState(() {
      _index = 0;
      _ended = false;
    });
  }

  /// Swiping towards the start of the line goes on, away from it goes back.
  void _swiped(DragEndDetails details, TextDirection direction) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity == 0) return;
    final towardsStart = direction == TextDirection.ltr
        ? velocity < 0
        : velocity > 0;
    if (_ended) {
      if (!towardsStart) setState(() => _ended = false);
    } else if (towardsStart) {
      _next();
    } else {
      _previous();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final picture = widget.pictures[_index];
    final asset = picture.asset;
    final ideas =
        widget.ideas ??
        [
          l10n.momentsIdeaLike,
          l10n.momentsIdeaCatchesEye,
          l10n.momentsIdeaTalkOrMove,
        ];
    final idea = ideas[_index % ideas.length];
    final stacked = MediaQuery.textScalerOf(context).scale(17) / 17 >= 1.5;

    final List<Widget> children;
    if (_ended) {
      children = [
        Semantics(
          header: true,
          child: MomentsCappedText(
            l10n.momentsLookEnd(widget.themeShortName),
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapDisplay,
          ),
        ),
        const SizedBox(height: gmMSheetInset),
        MomentsPrimaryButton(label: l10n.momentsLookAgain, onTap: _lookAgain),
        const SizedBox(height: gmMBoxInset),
        MomentsOutlineButton(
          label: l10n.momentsChooseAnotherTheme,
          onTap: widget.onChooseAnother,
        ),
        const SizedBox(height: gmMBoxInset),
        MomentsOutlineButton(label: l10n.momentsGoHome, onTap: widget.onGoHome),
      ];
    } else {
      final previous = Opacity(
        opacity: _index == 0 ? gmMDimmedOpacity : 1,
        child: MomentsOutlineButton(
          label: l10n.togetherPrevious,
          icon: GmMIcon.arrowLeft,
          onTap: _index == 0 ? null : _previous,
        ),
      );
      final next = MomentsPrimaryButton(
        label: l10n.togetherNext,
        icon: GmMIcon.arrowRight,
        onTap: _next,
      );
      children = [
        MomentsCappedText(
          l10n.momentsLookCount(
            widget.themeName,
            _index + 1,
            widget.pictures.length,
          ),
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          cap: gmMCapSmall,
        ),
        const SizedBox(height: gmMStack),
        if (widget.showIdeas) ...[
          MomentsPromptBox(
            title: l10n.momentsConversationIdea,
            body: _ideaOpen ? idea : null,
            action: MomentsOutlineButton(
              compact: true,
              label: _ideaOpen ? l10n.momentsHide : l10n.momentsShow,
              onTap: () => setState(() => _ideaOpen = !_ideaOpen),
            ),
          ),
          const SizedBox(height: gmMSheetInset),
        ],
        if (stacked) ...[
          next,
          const SizedBox(height: gmMBoxInset),
          previous,
        ] else
          Row(
            children: [
              Expanded(child: previous),
              const SizedBox(width: gmMBoxInset),
              Expanded(child: next),
            ],
          ),
      ];
    }

    final direction = Directionality.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (details) => _swiped(details, direction),
      child: MomentsSceneLayout(
        // The drawing is shown whole on paper; only bundled drawings come
        // here, so there is always an asset. The end shows the theme's
        // cover scene instead, full bleed.
        scene: _ended ? widget.themeScene : AssetImage(asset!),
        sceneFit: _ended ? BoxFit.cover : BoxFit.contain,
        sceneBackground: _ended ? null : gmMPlayerTextSecondary,
        sceneLabel: _ended ? null : picture.visibleSemanticLabel(l10n),
        onBack: widget.onBack,
        backLabel: l10n.commonBack,
        children: children,
      ),
    );
  }
}
