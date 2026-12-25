import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_family_photos_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// One painted picture of a few, for looking at together (`GM_REDESIGN`): the
/// one screen of Today's pictures and of a scene in Look together.
///
/// The way out and the round Look closer stand on the picture; under it which
/// picture this is, its name, one conversation idea, and Previous and Next.
/// Previous is dimmed on the first picture and Next is Finish on the last, so
/// neither ever moves. The caller wraps it in the player theme, keeps it in
/// place from one picture to the next and owns the navigation.
class MomentsPictureView extends StatefulWidget {
  const new({
    required this.picture,
    required this.spoken,
    required this.group,
    required this.index,
    required this.count,
    required this.title,
    required this.idea,
    required this.exit,
    required this.onPrevious,
    required this.onNext,
    super.key,
    this.livePicture,
    this.foil = false,
    this.framed = false,
  });

  final ImageProvider picture;

  /// The picture's living version, shown in place of [picture]; Look closer
  /// shows the still one.
  final Widget? livePicture;

  /// What a screen reader says for the picture.
  final String spoken;

  /// What the pictures belong to: "Today's pictures", or a theme's name.
  final String group;

  /// Which of [count] pictures this is, from 0.
  final int index;
  final int count;
  final String title;

  /// The full idea sentence; null when the carer turned ideas off.
  final String? idea;

  /// The way out (`MomentsExitButton`).
  final Widget exit;

  /// Not called on the first picture.
  final VoidCallback onPrevious;

  /// Next, or Finish on the last picture.
  final VoidCallback onNext;

  /// The scene has its own sound and movement: the picture gets the foil.
  final bool foil;

  /// A picture of one thing (simple or photo-style): shown whole in a frame,
  /// not cut to fill the top of the screen as a painted scene is.
  final bool framed;

  @override
  State<MomentsPictureView> createState() => _MomentsPictureViewState();
}

class _MomentsPictureViewState extends State<MomentsPictureView> {
  /// Stays as the person left it from one picture to the next.
  bool _ideaOpen = true;

  void _lookCloser() => Navigator.of(context).push(
    MomentsPlayerRoute<void>(
      builder: (_) => MomentsPhotoCloser(
        photo: widget.picture,
        spoken: widget.spoken,
        canHide: false,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final last = widget.index == widget.count - 1;
    final phone = !MomentsFormFactor.from(context).isTablet;
    return MomentsSceneLayout(
      scene: widget.picture,
      sceneBackground: !widget.framed
          ? null
          : phone
          ? scheme.surface
          : scheme.surfaceContainerLowest,
      pictureArea: !widget.framed
          ? null
          : MomentsOnSheet(
              // Only a phone's page is the colour of the buttons.
              active: phone,
              child: MomentsPhotoArea(
                photo: widget.picture,
                spoken: widget.spoken,
                exit: widget.exit,
                closerLabel: l10n.momentsLookCloser,
                onCloser: _lookCloser,
                framed: true,
              ),
            ),
      livePicture: widget.livePicture,
      sceneLabel: widget.spoken,
      foil: widget.foil,
      holdButtons: true,
      topAction: widget.exit,
      topEndAction: MomentsRoundIconButton(
        icon: GmMIcon.expand,
        label: l10n.momentsLookCloser,
        onTap: _lookCloser,
      ),
      children: [
        // One heading, read again for each new picture.
        Semantics(
          header: true,
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: gmMStackTight,
            children: [
              MomentsCappedText(
                l10n.momentsLookCount(
                  widget.group,
                  widget.index + 1,
                  widget.count,
                ),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                cap: gmMCapSmall,
              ),
              MomentsCappedText(
                widget.title,
                style: theme.textTheme.displaySmall?.copyWith(
                  color: scheme.onSurface,
                ),
                cap: gmMCapDisplay,
              ),
            ],
          ),
        ),
        const SizedBox(height: gmMSheetInset),
        if (widget.idea case final idea?) ...[
          MomentsPromptBox(
            title: l10n.momentsConversationIdea,
            body: _ideaOpen ? idea : null,
            action: MomentsOutlineButton(
              compact: true,
              label: _ideaOpen ? l10n.momentsHide : l10n.momentsShow,
              alternative: _ideaOpen ? l10n.momentsShow : l10n.momentsHide,
              onTap: () => setState(() => _ideaOpen = !_ideaOpen),
            ),
          ),
          const SizedBox(height: gmMSheetInset),
        ],
        MomentsStepButtons(
          previousLabel: l10n.togetherPrevious,
          nextLabel: last ? l10n.momentsFinish : l10n.togetherNext,
          otherNextLabel: last ? l10n.togetherNext : l10n.momentsFinish,
          nextIcon: last ? GmMIcon.check : GmMIcon.arrowRight,
          onPrevious: widget.index == 0 ? null : widget.onPrevious,
          onNext: widget.onNext,
        ),
      ],
    );
  }
}

/// The ways on when the pictures are finished: Look again, then Themes and
/// Home in one row. Opened from the carer area ([onDone]), Done takes the
/// place of Home and returns to the page it was opened from.
class MomentsLookEndButtons extends StatelessWidget {
  const new({
    required this.onLookAgain,
    required this.onThemes,
    super.key,
    this.onDone,
  });

  final VoidCallback onLookAgain;
  final VoidCallback onThemes;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final done = onDone;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gmMBoxInset,
      children: [
        MomentsPrimaryButton(
          label: l10n.momentsLookAgain,
          icon: GmMIcon.restart,
          onTap: onLookAgain,
        ),
        MomentsButtonRow([
          MomentsRowButton(
            label: l10n.momentsLibraryThemes,
            icon: GmMIcon.themes,
            onTap: onThemes,
          ),
          if (done == null)
            MomentsRowButton(
              label: l10n.momentsHome,
              icon: GmMIcon.home,
              onTap: () => Navigator.popUntil(context, (r) => r.isFirst),
            )
          else
            MomentsRowButton(
              label: l10n.commonDone,
              icon: GmMIcon.check,
              onTap: done,
            ),
        ]),
      ],
    );
  }
}
