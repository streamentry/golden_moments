import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments_icon.dart';
import 'package:golden_moments/shared/moments/moments_layout.dart';
import 'package:golden_moments/shared/moments/moments_motion.dart';
import 'package:golden_moments/shared/moments/moments_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// The upper part of a family photo's screen, for
/// `MomentsSceneLayout.pictureArea`: Back at the start, [actions] at the end,
/// and below them the photo, always whole. Nothing is drawn over it.
///
/// Actions that do not fit beside Back at large text go under one another.
class MomentsPhotoArea extends StatelessWidget {
  const new({
    required this.photo,
    required this.spoken,
    required this.backLabel,
    required this.onBack,
    required this.onPhotoTap,
    required this.actions,
    super.key,
  });

  final ImageProvider photo;

  /// What a screen reader says for the photo.
  final String spoken;
  final String backLabel;
  final VoidCallback onBack;

  /// A touch on the photo; one of [actions] does the same, so a screen reader
  /// is not told about it twice.
  final VoidCallback onPhotoTap;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final form = MomentsFormFactor.from(context);
    final safe = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        gmMBoxInset,
        safe.top + gmMBoxInset,
        gmMBoxInset,
        switch (form) {
          // The sheet below keeps its own distance.
          MomentsFormFactor.tabletPortrait => 0,
          MomentsFormFactor.tabletLandscape => gmMBoxInset + safe.bottom,
          MomentsFormFactor.phone => gmMBoxInset,
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: gmMStackTight,
            children: [
              MomentsRoundIconButton(
                icon: GmMIcon.arrowLeft,
                label: backLabel,
                onTap: onBack,
              ),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: gmMStackTight,
                  runSpacing: gmMStackTight,
                  children: actions,
                ),
              ),
            ],
          ),
          const SizedBox(height: gmMBoxInset),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: gmMPhotoMinHeight),
              // Filled, not sized by it: the photo's own size never decides
              // how tall the screen is.
              child: Stack(
                children: [
                  Positioned.fill(
                    child: MomentsCrossFade(
                      child: Semantics(
                        key: ValueKey(photo),
                        image: true,
                        label: spoken,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTap: onPhotoTap,
                          child: MomentsWholePhoto(photo),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [photo] as large as its box allows, never cropped. One that cannot be
/// shown leaves a quiet picture mark.
class MomentsWholePhoto extends StatelessWidget {
  const new(this.photo, {super.key});

  final ImageProvider photo;

  @override
  Widget build(BuildContext context) => Image(
    image: photo,
    fit: BoxFit.contain,
    width: double.infinity,
    height: double.infinity,
    excludeFromSemantics: true,
    errorBuilder: (context, _, _) => Center(
      child: MomentsIcon(
        GmMIcon.photo,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// What just happened to the photo, in the place of the conversation idea:
/// a mark, the words and, when it can be taken back, one button.
class MomentsPhotoMessage extends StatelessWidget {
  const new(this.text, {super.key, this.problem = false, this.action});

  final String text;
  final bool problem;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final large =
        MediaQuery.textScalerOf(context).scale(gmMCapSmall) / gmMCapSmall >=
        gmMCarerStackedScale;
    final words = Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gmMStackTight,
        children: [
          MomentsIcon(
            problem ? GmMIcon.alert : GmMIcon.done,
            color: scheme.onSurface,
          ),
          Expanded(
            child: MomentsCappedText(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w400,
                fontVariations: const [FontVariation.weight(400)],
                height: 1.3,
              ),
              cap: gmMCapSmall,
            ),
          ),
        ],
      ),
    );
    final action = this.action;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(gmMRadiusBox),
      ),
      child: Padding(
        padding: const EdgeInsets.all(gmMBoxInset),
        child: action == null
            ? words
            : large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: gmMStack,
                children: [words, action],
              )
            : Row(
                spacing: gmMBoxInset,
                children: [
                  Expanded(child: words),
                  action,
                ],
              ),
      ),
    );
  }
}
