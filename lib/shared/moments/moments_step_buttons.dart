import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments_icon.dart';
import 'package:golden_moments/shared/moments/moments_layout.dart';
import 'package:golden_moments/shared/moments/moments_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Previous and Next under one picture of a few, in a `MomentsSceneLayout`.
///
/// Both are always there: on the first picture Previous is dimmed and does
/// nothing ([onPrevious] null), so Next never moves. Side by side while both
/// words fit on one line, first with their icons, then without; otherwise one
/// above the other with the main button first. It measures the words rather
/// than going by a text size, so it holds in every language.
class MomentsStepButtons extends StatelessWidget {
  const new({
    required this.previousLabel,
    required this.nextLabel,
    required this.onPrevious,
    required this.onNext,
    super.key,
    this.nextIcon = GmMIcon.arrowRight,
  });

  final String previousLabel;
  final String nextLabel;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final GmMIcon nextIcon;

  @override
  Widget build(BuildContext context) {
    final content = MomentsFormFactor.sceneContentWidth(
      MediaQuery.sizeOf(context),
    );
    final half = (content - gmMBoxInset) / 2;
    // Previous has an outline inside its box, the main button none.
    final previousRoom =
        half -
        2 * (gmMChipInsetX + gmMStrokeControl) -
        _width(context, previousLabel);
    final nextRoom = half - 2 * gmMSheetInset - _width(context, nextLabel);
    const icon = gmMIconSize + gmMStackTight;
    final sideBySide = previousRoom >= 0 && nextRoom >= 0;
    final icons = !sideBySide || (previousRoom >= icon && nextRoom >= icon);

    final previous = Opacity(
      opacity: onPrevious == null ? gmMDimmedOpacity : 1,
      child: MomentsOutlineButton(
        label: previousLabel,
        icon: icons ? GmMIcon.arrowLeft : null,
        onTap: onPrevious,
      ),
    );
    final next = MomentsPrimaryButton(
      label: nextLabel,
      icon: icons ? nextIcon : null,
      onTap: onNext,
    );
    if (!sideBySide) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gmMBoxInset,
        children: [next, previous],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          // Level with the face of the taller main button, not its ledge.
          child: Padding(
            padding: const EdgeInsets.only(
              top: (gmTargetHero - gmTargetPrimary) / 2,
            ),
            child: previous,
          ),
        ),
        const SizedBox(width: gmMBoxInset),
        Expanded(child: next),
      ],
    );
  }

  /// How wide [label] is on one line, as the buttons draw it.
  double _width(BuildContext context, String label) {
    final style = Theme.of(context).textTheme.labelLarge;
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textScaler: MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: gmMCapButton / (style?.fontSize ?? gmMCapButton)),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    // A hair of room, so rounding never breaks the word.
    return width.ceilToDouble() + 1;
  }
}

/// Something the carer should know on a player screen ("This day could not
/// be saved."): an alert mark and the text on the raised green of the
/// conversation box. Never red; nothing went wrong for the player.
class MomentsPlayerNotice extends StatelessWidget {
  const new({required this.child, super.key});

  /// The text.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(gmMRadiusBox),
      ),
      child: Padding(
        padding: const EdgeInsets.all(gmMBoxInset),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gmMStackTight,
          children: [
            MomentsIcon(GmMIcon.alert, color: scheme.onSurfaceVariant),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
