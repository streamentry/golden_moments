import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments_icon.dart';
import 'package:golden_moments/shared/moments/moments_layout.dart';
import 'package:golden_moments/shared/moments/moments_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Previous and Next under one picture of a few, in a `MomentsSceneLayout`:
/// Previous is a round button with only its arrow, spoken as [previousLabel];
/// Next takes the rest of the row (DESIGN.md › Button rows).
///
/// Both are always there: on the first picture Previous is dimmed and does
/// nothing ([onPrevious] null), so Next never moves. With [otherNextLabel],
/// the words Next has at another time ("Finish"), the row keeps the room of
/// the longer ones, so its height is the same on every picture.
class MomentsStepButtons extends StatelessWidget {
  const new({
    required this.previousLabel,
    required this.nextLabel,
    required this.onPrevious,
    required this.onNext,
    super.key,
    this.otherNextLabel,
    this.nextIcon = GmMIcon.arrowRight,
  });

  final String previousLabel;
  final String nextLabel;
  final String? otherNextLabel;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final GmMIcon nextIcon;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final content = MomentsFormFactor.sceneContentWidth(size);
    final width = MomentsFormFactor.of(size).isTablet
        ? content
        : math.min(content, gmMButtonMaxWidth);
    final words =
        width -
        gmTargetHero -
        gmMBoxInset -
        2 * gmMSheetInset -
        gmMIconSize -
        gmMButtonGap;
    final style = Theme.of(context).textTheme.labelLarge;
    var height = gmTargetHero;
    for (final label in [nextLabel, ?otherNextLabel]) {
      height = math.max(
        height,
        momentsTextHeight(context, label, style, gmMCapButton, words) +
            2 * gmMStackTight,
      );
    }
    return Align(
      heightFactor: 1,
      child: SizedBox(
        width: width,
        child: Row(
          children: [
            // Level with the face of the main button, not with its ledge.
            Padding(
              padding: const EdgeInsets.only(bottom: gmMLedge),
              child: Opacity(
                opacity: onPrevious == null ? gmMDimmedOpacity : 1,
                child: MomentsRoundIconButton(
                  outlined: true,
                  icon: GmMIcon.arrowLeft,
                  label: previousLabel,
                  onTap: onPrevious,
                ),
              ),
            ),
            const SizedBox(width: gmMBoxInset),
            Expanded(
              child: MomentsPrimaryButton(
                label: nextLabel,
                icon: nextIcon,
                minHeight: height,
                onTap: onNext,
              ),
            ),
          ],
        ),
      ),
    );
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
