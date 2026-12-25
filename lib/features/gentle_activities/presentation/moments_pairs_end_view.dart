import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The end of Picture pairs of a theme (`GM_REDESIGN`): the theme's cover
/// scene, "The garden pictures are together again.", one conversation idea,
/// Play again and Themes, with Home over the picture. No score and no count.
/// The caller wraps it in the player theme and owns the navigation.
class MomentsPairsEndView extends StatefulWidget {
  const new({
    required this.scene,
    required this.themeName,
    required this.idea,
    required this.onPlayAgain,
    required this.onChooseAnotherTheme,
    required this.onGoHome,
    super.key,
    this.showIdeas = true,
    this.foil = false,
  });

  final ImageProvider scene;

  /// The short lower-case theme name ("garden").
  final String themeName;

  /// The full idea sentence ("Ask: “…”").
  final String idea;
  final VoidCallback onPlayAgain;
  final VoidCallback onChooseAnotherTheme;
  final VoidCallback onGoHome;

  /// False when a carer turned conversation ideas off.
  final bool showIdeas;

  /// A scene with sound and movement: the picture gets the foil.
  final bool foil;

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
    return MomentsSceneLayout(
      foil: widget.foil,
      scene: widget.scene,
      topAction: MomentsExitButton(
        label: l10n.momentsHome,
        icon: GmMIcon.home,
        onTap: widget.onGoHome,
      ),
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: MomentsCappedText(
            l10n.momentsPairsEnd(widget.themeName),
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapDisplay,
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
        MomentsPrimaryButton(
          label: l10n.commonPlayAgain,
          icon: GmMIcon.restart,
          onTap: widget.onPlayAgain,
        ),
        const SizedBox(height: gmMBoxInset),
        MomentsButtonRow([
          MomentsRowButton(
            label: l10n.momentsLibraryThemes,
            icon: GmMIcon.themes,
            onTap: widget.onChooseAnotherTheme,
          ),
        ]),
      ],
    );
  }
}
