import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The end of a board of Picture pairs (`GM_REDESIGN`): one of its pictures
/// whole and as large as it fits, "The flower pictures are together again.",
/// one conversation idea and the ways on ([MomentsRoundEndButtons]), with Home
/// above. No score and no count. For family photos no name is written and
/// nothing is asked about who is in them. The caller wraps it in the player
/// theme and owns the navigation.
class MomentsPairsEndView extends StatefulWidget {
  const new({
    required this.picture,
    required this.spoken,
    required this.themeName,
    required this.idea,
    required this.onPlayAgain,
    required this.onThemes,
    required this.onGoHome,
    super.key,
    this.onPictures,
    this.onDone,
    this.showIdeas = true,
  });

  /// Null when none of the pictures can be shown any more.
  final ImageProvider? picture;

  /// What a screen reader says for [picture]; for a family photo its number,
  /// never a name.
  final String spoken;

  /// The short lower-case theme name ("flower"); null for family photos.
  final String? themeName;

  /// The full idea sentence ("Ask: “…”").
  final String idea;
  final VoidCallback onPlayAgain;
  final VoidCallback onThemes;

  /// Null when the theme has no other pictures to choose.
  final VoidCallback? onPictures;
  final VoidCallback onGoHome;

  /// Opened from the carer area: Done takes the place of Home.
  final VoidCallback? onDone;

  /// False when a carer turned conversation ideas off.
  final bool showIdeas;

  @override
  State<MomentsPairsEndView> createState() => _MomentsPairsEndViewState();
}

class _MomentsPairsEndViewState extends State<MomentsPairsEndView> {
  bool _ideaOpen = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final exit = momentsEndExit(
      l10n,
      onGoHome: widget.onGoHome,
      onDone: widget.onDone,
    );
    final picture = widget.picture;
    final phone = !MomentsFormFactor.from(context).isTablet;
    final themeName = widget.themeName;
    return MomentsSceneLayout(
      scene: picture ?? momentsHomeScene,
      // On a phone the picture stands on the page itself, as in the drawing;
      // on an iPad the sheet with the words needs a ground of its own.
      sceneBackground: picture == null
          ? null
          : phone
          ? scheme.surface
          : scheme.surfaceContainerLowest,
      pictureArea: picture == null
          ? null
          : MomentsOnSheet(
              active: phone,
              child: MomentsPhotoArea(
                photo: picture,
                spoken: widget.spoken,
                exit: exit,
                framed: true,
              ),
            ),
      topAction: exit,
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: MomentsCappedText(
            themeName == null
                ? l10n.momentsPairsEndFamilyPhotos
                : l10n.momentsPairsEnd(themeName),
            style: theme.textTheme.titleLarge?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapTitle,
          ),
        ),
        if (widget.showIdeas) ...[
          const SizedBox(height: gmMSheetInset),
          MomentsPromptBox(
            title: l10n.momentsConversationIdea,
            body: _ideaOpen ? widget.idea : null,
            action: MomentsOutlineButton(
              compact: true,
              label: _ideaOpen ? l10n.momentsHide : l10n.momentsShow,
              alternative: _ideaOpen ? l10n.momentsShow : l10n.momentsHide,
              onTap: () => setState(() => _ideaOpen = !_ideaOpen),
            ),
          ),
        ],
        const SizedBox(height: gmMSheetInset),
        MomentsRoundEndButtons(
          onPlayAgain: widget.onPlayAgain,
          onThemes: widget.onThemes,
          onPictures: widget.onPictures,
        ),
      ],
    );
  }
}

/// The way out at the end of a round: Home, or Done when it was opened from
/// the carer area.
MomentsExitButton momentsEndExit(
  AppLocalizations l10n, {
  required VoidCallback onGoHome,
  required VoidCallback? onDone,
}) => onDone == null
    ? MomentsExitButton(
        label: l10n.momentsHome,
        icon: GmMIcon.home,
        onTap: onGoHome,
      )
    : MomentsExitButton(
        label: l10n.commonDone,
        icon: GmMIcon.check,
        onTap: onDone,
      );

/// The ways on after a round, whatever its pictures were: Play again, then
/// Themes and Pictures in one row. Without [onPictures], Themes fills the row.
class MomentsRoundEndButtons extends StatelessWidget {
  const new({
    required this.onPlayAgain,
    required this.onThemes,
    required this.onPictures,
    super.key,
  });

  final VoidCallback onPlayAgain;
  final VoidCallback onThemes;
  final VoidCallback? onPictures;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gmMBoxInset,
      children: [
        MomentsPrimaryButton(
          label: l10n.commonPlayAgain,
          icon: GmMIcon.restart,
          onTap: onPlayAgain,
        ),
        MomentsButtonRow([
          MomentsRowButton(
            label: l10n.momentsLibraryThemes,
            icon: GmMIcon.themes,
            onTap: onThemes,
          ),
          if (onPictures case final open?)
            MomentsRowButton(
              label: l10n.momentsPictures,
              icon: GmMIcon.pictures,
              onTap: open,
            ),
        ]),
      ],
    );
  }
}
