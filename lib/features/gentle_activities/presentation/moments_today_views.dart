import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The scenes of the Today session, in round order.
const momentsRosesScene = AssetImage('assets/images/moments/scene_roses.jpg');
const momentsShedScene = AssetImage('assets/images/moments/scene_shed.jpg');
const momentsVegScene = AssetImage('assets/images/moments/scene_veg.jpg');

/// A picture moment of the Today session (`GM_REDESIGN`): the scene, a
/// round label, an optional title, one conversation idea and one button on
/// to the next step. Take a break sits at the picture's top-start corner, in
/// the same place as on the board. Nothing here is marked, timed or counted;
/// every step forward is a tap. The caller wraps it in the player theme and
/// owns the navigation.
class MomentsPictureMomentView extends StatefulWidget {
  const new({
    required this.scene,
    required this.roundLabel,
    required this.idea,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimary,
    required this.onTakeBreak,
    super.key,
    this.title,
    this.showIdeas = true,
    this.foil = false,
    this.livePicture,
    this.wholePicture = false,
    this.spoken = '',
  });

  final ImageProvider scene;

  /// [scene] is a single picture, not a painted one: it is shown whole in a
  /// frame, as at the end of a game (`MomentsPairsEndView`).
  final bool wholePicture;

  /// What a screen reader says for a [wholePicture].
  final String spoken;

  /// The scene's living version, shown in place of [scene] when it has one.
  final Widget? livePicture;

  /// "Round 1 of 3".
  final String roundLabel;

  /// Null when there is nothing to say about the picture.
  final String? title;

  /// The full idea sentence ("Ask: “…”").
  final String idea;
  final String primaryLabel;
  final GmMIcon primaryIcon;
  final VoidCallback onPrimary;
  final VoidCallback onTakeBreak;

  /// False when a carer turned conversation ideas off.
  final bool showIdeas;

  /// The scene has its own sound and movement: the picture gets the foil.
  final bool foil;

  @override
  State<MomentsPictureMomentView> createState() =>
      _MomentsPictureMomentViewState();
}

class _MomentsPictureMomentViewState extends State<MomentsPictureMomentView> {
  bool _ideaOpen = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = widget.title;
    final whole = widget.wholePicture;
    final takeBreak = MomentsSecondaryButton(
      icon: GmMIcon.pause,
      label: l10n.momentsTakeABreak,
      onTap: widget.onTakeBreak,
    );
    return MomentsSceneLayout(
      scene: widget.scene,
      foil: widget.foil,
      livePicture: widget.livePicture,
      sceneBackground: whole ? momentsWholePictureGround(context) : null,
      pictureArea: whole
          ? MomentsOnSheet(
              active: !MomentsFormFactor.from(context).isTablet,
              child: MomentsPhotoArea(
                photo: widget.scene,
                spoken: widget.spoken,
                exit: takeBreak,
                framed: true,
              ),
            )
          : null,
      topAction: takeBreak,
      children: [
        MomentsCappedText(
          widget.roundLabel,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          cap: gmMCapSmall,
        ),
        if (title != null) ...[
          const SizedBox(height: gmMStackTight),
          Semantics(
            header: true,
            child: MomentsCappedText(
              title,
              style: theme.textTheme.displaySmall?.copyWith(
                color: scheme.onSurface,
              ),
              cap: gmMCapDisplay,
            ),
          ),
        ],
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
          label: widget.primaryLabel,
          icon: widget.primaryIcon,
          onTap: widget.onPrimary,
        ),
      ],
    );
  }
}

/// The ground of a single picture shown whole: on a phone it stands on the
/// page itself; on an iPad the sheet with the words needs one of its own.
Color momentsWholePictureGround(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return MomentsFormFactor.from(context).isTablet
      ? scheme.surfaceContainerLowest
      : scheme.surface;
}

/// The end of the Today session (`GM_REDESIGN`): the garden scene, one
/// sentence, three small pictures of where the session went, Home and One
/// more round. No score, no count, no streak, and the sentence is
/// the same at every time of day. The caller wraps it in the player theme
/// and owns the navigation.
///
/// A scene of the scene list passes its own [scene], its two corners as
/// [cards] and its own button labels; two cards always stack.
class MomentsSessionEndView extends StatelessWidget {
  const new({
    super.key,
    this.onBackToHome,
    this.onOneMoreRound,
    this.buttons,
    this.scene,
    this.title,
    this.cards,
    this.primaryLabel,
    this.primaryIcon = GmMIcon.home,
    this.secondaryLabel,
    this.secondaryIcon = GmMIcon.plus,
    this.topAction,
    this.foil = false,
  });

  /// The primary button ("Home" unless [primaryLabel] says else).
  final VoidCallback? onBackToHome;

  /// The outline button ("One more round" unless [secondaryLabel] says else).
  final VoidCallback? onOneMoreRound;

  /// Takes the place of both buttons (Look together).
  final Widget? buttons;
  final ImageProvider? scene;

  /// The sentence at the top; Today's garden afternoon when null.
  final String? title;
  final List<({String label, ImageProvider image})>? cards;
  final String? primaryLabel;
  final GmMIcon primaryIcon;
  final String? secondaryLabel;
  final GmMIcon secondaryIcon;

  /// The way out over the picture, where [buttons] has none.
  final Widget? topAction;

  /// A scene with sound and movement: the picture gets the foil.
  final bool foil;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cards =
        this.cards ??
        [
          (label: l10n.momentsRoses, image: momentsRosesScene),
          (label: l10n.momentsShed, image: momentsShedScene),
          (label: l10n.momentsVegetables, image: momentsVegScene),
        ];
    // Three cards side by side only while every name fits on one line in
    // its card; otherwise each card is a row of its own, so a name never
    // breaks inside a word ("Vegetable-s").
    final content = MomentsFormFactor.sceneContentWidth(
      MediaQuery.sizeOf(context),
    );
    final labelRoom = (content - 2 * gmMTileGap) / 3 - 2 * gmMTileInset;
    final scaler = MediaQuery.textScalerOf(context);
    final stacked = cards.any((card) {
      final style = _SessionCard.style(context);
      final painter = TextPainter(
        text: TextSpan(text: card.label, style: style),
        // The same cap MomentsCappedText applies to the name.
        textScaler: scaler.clamp(
          maxScaleFactor: gmMCapSmall / (style?.fontSize ?? gmMCapSmall),
        ),
        textDirection: Directionality.of(context),
        maxLines: 1,
      )..layout();
      final tooWide = painter.width > labelRoom;
      painter.dispose();
      return tooWide;
    });
    return MomentsSceneLayout(
      scene: scene ?? momentsHomeScene,
      topAction: topAction,
      foil: foil,
      children: [
        Semantics(
          header: true,
          child: MomentsCappedText(
            title ?? l10n.momentsLovelyAfternoon,
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapDisplay,
          ),
        ),
        const SizedBox(height: gmMSheetInset),
        // At large text a card is a row of its own, so a name never breaks
        // inside a word.
        if (stacked || cards.length < 3)
          for (final (i, card) in cards.indexed) ...[
            if (i > 0) const SizedBox(height: gmMTileGap),
            _SessionCard(label: card.label, image: card.image, wide: true),
          ]
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, card) in cards.indexed) ...[
                if (i > 0) const SizedBox(width: gmMTileGap),
                Expanded(
                  child: _SessionCard(label: card.label, image: card.image),
                ),
              ],
            ],
          ),
        const SizedBox(height: gmMSheetInset),
        if (buttons case final buttons?)
          buttons
        else ...[
          MomentsPrimaryButton(
            label: primaryLabel ?? l10n.momentsHome,
            icon: primaryIcon,
            onTap: onBackToHome,
          ),
          const SizedBox(height: gmMBoxInset),
          MomentsButtonRow([
            MomentsRowButton(
              label: secondaryLabel ?? l10n.momentsOneMoreRound,
              icon: secondaryIcon,
              onTap: onOneMoreRound,
            ),
          ]),
        ],
      ],
    );
  }
}

/// A small picture with its name: decorative, not a button.
class _SessionCard extends StatelessWidget {
  const new({required this.label, required this.image, this.wide = false});

  final String label;
  final ImageProvider image;
  final bool wide;

  /// The name's style, shared with the measuring in the session end.
  static TextStyle? style(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurface,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = style(context);
    final picture = ClipRRect(
      borderRadius: BorderRadius.circular(gmMRadiusTileImage),
      child: ColoredBox(
        color: scheme.surfaceContainerHigh,
        child: Image(
          image: image,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const SizedBox.expand(),
        ),
      ),
    );
    final text = MomentsCappedText(
      label,
      style: labelStyle,
      cap: gmMCapSmall,
      textAlign: wide ? TextAlign.start : TextAlign.center,
    );
    return Semantics(
      label: label,
      image: true,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(gmMRadiusTile),
        ),
        child: Padding(
          padding: const EdgeInsets.all(gmMTileInset),
          child: wide
              ? Row(
                  children: [
                    SizedBox(
                      width: gmTargetPrimary,
                      height: gmTargetPrimary,
                      child: picture,
                    ),
                    const SizedBox(width: gmMBoxInset),
                    Expanded(child: text),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AspectRatio(aspectRatio: 1, child: picture),
                    const SizedBox(height: gmMStackTight),
                    text,
                  ],
                ),
        ),
      ),
    );
  }
}
