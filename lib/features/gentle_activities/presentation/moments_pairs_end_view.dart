import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The end of Picture pairs of a theme (`GM_REDESIGN`): the theme's cover
/// scene, "The garden pictures are together again.", one conversation idea,
/// Play again and Themes, with Home over the picture. No score and no count.
/// The caller wraps it in the player theme and owns the navigation.
class MomentsPairsEndView extends StatefulWidget {
  const new({
    required ImageProvider this.scene,
    required String this.themeName,
    required this.idea,
    required this.onPlayAgain,
    required this.onChooseAnotherTheme,
    required this.onGoHome,
    super.key,
    this.showIdeas = true,
    this.foil = false,
  }) : photo = null,
       spoken = '';

  /// The end of a board of family photos: [photo] whole and as large as it
  /// fits, in place of a theme's cover. No name is written and nothing is asked
  /// about who is in it. Null when none of them can be shown any more.
  const new familyPhotos({
    required this.photo,
    required this.spoken,
    required this.idea,
    required this.onPlayAgain,
    required this.onChooseAnotherTheme,
    required this.onGoHome,
    super.key,
    this.showIdeas = true,
  }) : scene = null,
       themeName = null,
       foil = false;

  /// The theme's cover; null for family photos.
  final ImageProvider? scene;
  final ImageProvider? photo;

  /// What a screen reader says for [photo]: its number, never a name.
  final String spoken;

  /// The short lower-case theme name ("garden"); null for family photos.
  final String? themeName;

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
    final exit = MomentsExitButton(
      label: l10n.momentsHome,
      icon: GmMIcon.home,
      onTap: widget.onGoHome,
    );
    final photo = widget.photo;
    final phone = !MomentsFormFactor.from(context).isTablet;
    final themeName = widget.themeName;
    return MomentsSceneLayout(
      foil: widget.foil,
      scene: photo ?? widget.scene ?? momentsHomeScene,
      // On a phone the photo stands on the page itself, as in the drawing; on
      // an iPad the sheet with the words needs a ground of its own.
      sceneBackground: photo == null
          ? null
          : phone
          ? scheme.surface
          : scheme.surfaceContainerLowest,
      pictureArea: photo == null
          ? null
          : MomentsPhotoArea(
              photo: photo,
              spoken: widget.spoken,
              // The button is the colour of this page, so it takes the tone of
              // the idea box to be seen.
              exit: phone
                  ? Theme(
                      data: theme.copyWith(
                        colorScheme: scheme.copyWith(
                          surface: scheme.surfaceContainerHigh,
                          surfaceContainerHigh: scheme.surfaceContainerLowest,
                        ),
                      ),
                      child: exit,
                    )
                  : exit,
              framed: true,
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
            // Smaller for photos, so that the photo keeps the room.
            style:
                (photo == null
                        ? theme.textTheme.displaySmall
                        : theme.textTheme.titleLarge)
                    ?.copyWith(color: scheme.onSurface),
            cap: photo == null ? gmMCapDisplay : gmMCapTitle,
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
