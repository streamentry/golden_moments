import 'dart:math' as math;

import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments_foil.dart';
import 'package:golden_moments/shared/moments/moments_icon.dart';
import 'package:golden_moments/shared/moments/moments_layout.dart';
import 'package:golden_moments/shared/moments/moments_loading_widgets.dart';
import 'package:golden_moments/shared/moments/moments_top_blur.dart';
import 'package:golden_moments/shared/moments/moments_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// The smallest share of the screen height the scene picture keeps.
const double momentsSceneMinFraction = 0.35;

/// A player screen with a scene picture on top and the content below it on
/// the sheet green ("Take a break", end of a round).
///
/// The picture is full width, cover-cropped, decorative and rounded at its
/// bottom corners. It takes the height the content leaves, but never less
/// than [momentsSceneMinFraction] of the screen; when the text is large or
/// the screen short, the whole page scrolls instead of overflowing. On a
/// wide screen the content is centred at most [gmMSheetMaxWidth] wide.
///
/// On an iPad held upright the picture fills the whole screen behind and the
/// content is a rounded sheet [gmMTabletSheetWidth] wide, docked at the
/// bottom centre (the picture is shown whole, on [sceneBackground], above the
/// sheet when [sceneFit] is not cover). On an iPad on its side the
/// screen splits 50/50: the picture on the start half, the content on the
/// sheet colour on the other half in a column at most
/// [gmMTabletSideColumn] wide, centred in that half. Back and the corner
/// actions stay on the picture.
///
/// A square drawing can be shown whole: pass [sceneFit] `BoxFit.contain`
/// and a [sceneBackground] colour. With [sceneLabel] the picture is named
/// for screen readers; without it the picture is decorative. With [onBack]
/// a round Back button sits at the picture's top-start corner, spoken as
/// [backLabel]. [cornerActions] are stacked at the picture's bottom-end
/// corner (a round "Take a break" button, for example).
///
/// It sets no theme: callers wrap it in the player theme. The [children]
/// are measured with intrinsic sizes, so they must not contain a
/// `LayoutBuilder`.
class MomentsSceneLayout extends StatelessWidget {
  const new({
    required this.scene,
    required this.children,
    super.key,
    this.sceneFit = BoxFit.cover,
    this.sceneBackground,
    this.sceneOpacity = 1,
    this.sceneLabel,
    this.livePicture,
    this.onBack,
    this.backLabel,
    this.cornerActions = const [],
    this.foil = false,
    this.holdButtons = false,
    this.pictureArea,
  }) : assert(
         onBack == null || backLabel != null,
         'A Back button needs its spoken label.',
       );

  final ImageProvider scene;
  final List<Widget> children;
  final BoxFit sceneFit;

  /// Colour behind the picture, visible where [sceneFit] leaves room.
  final Color? sceneBackground;

  /// How strongly the picture shows over [sceneBackground]; below 1 it is
  /// softened.
  final double sceneOpacity;

  /// Spoken name of the picture; null keeps it decorative.
  final String? sceneLabel;

  /// Shown in place of [scene] when the scene has a living version (sound
  /// and movement); [scene] stays its still picture.
  final Widget? livePicture;
  final VoidCallback? onBack;
  final String? backLabel;

  /// Widgets stacked, in order from the top, at the picture's bottom-end
  /// corner.
  final List<Widget> cornerActions;

  /// The scene has its own sound and movement (DESIGN.md › Pictures with
  /// sound and movement): on a phone a foil edge on the picture, fading in
  /// towards its bottom; on an iPad upright a foil edge on the sheet; on its
  /// side a foil line on the green side of the seam, fading at both ends.
  final bool foil;

  /// On an iPad on its side the content's bottom edge stays at one height
  /// ([gmMTabletSideHold] below the middle) and longer text grows upwards,
  /// so Next does not move from one picture to the next. Off, the content is
  /// centred.
  final bool holdButtons;

  /// Takes the place of the picture, with its Back button and corner actions,
  /// on [sceneBackground] (a family photo shown whole). It is measured with
  /// intrinsic sizes, like the [children].
  final Widget? pictureArea;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final form = MomentsFormFactor.from(context);
    final page = Scaffold(
      backgroundColor: scheme.surface,
      body: switch (form) {
        MomentsFormFactor.tabletLandscape => _split(context),
        MomentsFormFactor.tabletPortrait => _docked(context),
        MomentsFormFactor.phone => _stacked(context),
      },
    );
    return MomentsStatusBar(overPicture: true, child: page);
  }

  /// The picture's Back button and corner actions, laid over it.
  Widget _pictureStack(
    BuildContext context, {
    required bool rounded,
    bool withPicture = true,
  }) {
    final area = pictureArea;
    if (area != null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: sceneBackground,
          borderRadius: rounded
              ? const BorderRadius.vertical(
                  bottom: Radius.circular(gmMRadiusSheet),
                )
              : null,
        ),
        child: area,
      );
    }
    final topInset = MediaQuery.paddingOf(context).top;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (withPicture) _picture(rounded: rounded),
        if (withPicture) ...const [MomentsTopBlur(), MomentsTopShade()],
        if (onBack != null)
          PositionedDirectional(
            top: topInset + gmMBoxInset,
            start: gmMBoxInset,
            child: MomentsRoundIconButton(
              icon: GmMIcon.arrowLeft,
              label: backLabel!,
              onTap: onBack,
            ),
          ),
        if (cornerActions.isNotEmpty)
          PositionedDirectional(
            bottom: gmMBoxInset,
            end: gmMBoxInset,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: gmMBoxInset,
              children: cornerActions,
            ),
          ),
      ],
    );
  }

  /// iPad upright: the picture behind everything, the content on a sheet
  /// docked at the bottom centre. Back and the corner actions sit on the
  /// picture above the sheet. Too little room scrolls the page.
  Widget _docked(BuildContext context) {
    final whole = sceneFit != BoxFit.cover || pictureArea != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!whole) ...[
          _picture(rounded: false),
          const MomentsTopBlur(),
          const MomentsTopShade(),
        ] else if (sceneBackground != null)
          ColoredBox(color: sceneBackground!),
        LayoutBuilder(
          builder: (context, viewport) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: viewport.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight:
                              viewport.maxHeight * momentsSceneMinFraction,
                        ),
                        child: _pictureStack(
                          context,
                          rounded: false,
                          withPicture: whole,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        gmMSheetMargin,
                        gmMSection,
                        gmMSheetMargin,
                        gmMSheetInset,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: gmMTabletSheetWidth,
                          ),
                          child: MomentsFoil(
                            show: foil,
                            radius: const BorderRadius.all(
                              Radius.circular(gmMRadiusSheet),
                            ),
                            child: MomentsSheet(children: children),
                          ),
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
    );
  }

  /// Phone: the picture on top, the content below.
  Widget _stacked(BuildContext context) {
    return LayoutBuilder(
      builder: (context, viewport) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: viewport.maxHeight),
          // The picture fills what the content leaves; with too little
          // room the column grows past the screen and scrolls.
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: viewport.maxHeight * momentsSceneMinFraction,
                    ),
                    child: MomentsFoil(
                      show: foil,
                      radius: const BorderRadius.vertical(
                        bottom: Radius.circular(gmMRadiusSheet),
                      ),
                      fade: MomentsFoilFade.toBottom,
                      child: _pictureStack(context, rounded: true),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    gmMSheetInset,
                    gmMSheetInset,
                    gmMSheetInset,
                    gmMSheetInset,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: gmMSheetMaxWidth,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// iPad on its side: the picture on one half, the content on the other.
  Widget _split(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Row(
      children: [
        Expanded(child: _pictureStack(context, rounded: false)),
        if (foil)
          // Full height: on its own in the row the painter had no height,
          // so the line was never drawn and only the gap showed.
          const SizedBox(
            width: gmMStrokeFoil * 2,
            height: double.infinity,
            child: CustomPaint(
              painter: MomentsFoilPainter(
                fade: MomentsFoilFade.ends,
                line: true,
                inset: EdgeInsets.symmetric(vertical: gmMSheetInset * 2),
              ),
            ),
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, viewport) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: viewport.maxHeight),
                child: Align(
                  alignment: holdButtons
                      ? Alignment.bottomCenter
                      : Alignment.center,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      gmMSheetInset,
                      gmMSheetInset + padding.top,
                      gmMSheetInset,
                      holdButtons
                          ? math.max(
                              gmMSheetInset,
                              viewport.maxHeight / 2 - gmMTabletSideHold,
                            )
                          : gmMSheetInset,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: gmMTabletSideColumn,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _picture({required bool rounded}) {
    final picture = DecoratedBox(
      decoration: BoxDecoration(
        color: sceneBackground,
        borderRadius: rounded
            ? const BorderRadius.vertical(
                bottom: Radius.circular(gmMRadiusSheet),
              )
            : null,
      ),
      child: ClipRRect(
        borderRadius: rounded
            ? const BorderRadius.vertical(
                bottom: Radius.circular(gmMRadiusSheet),
              )
            : BorderRadius.zero,
        child:
            livePicture ??
            MomentsSceneImage(
              image: scene,
              fit: sceneFit,
              opacity: sceneOpacity,
            ),
      ),
    );
    final label = sceneLabel;
    return label == null
        ? ExcludeSemantics(child: picture)
        : Semantics(label: label, image: true, child: picture);
  }
}

/// A shade under the status bar at the top of a scene picture (hi-fi 3b), so
/// the time and the Back button stay legible on a bright picture.
class MomentsTopShade extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final shade = Theme.of(context).colorScheme.surfaceContainerLowest;
    final strong = shade.withValues(alpha: gmMSceneShadeOpacity);
    final bar = MediaQuery.paddingOf(context).top;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: SizedBox(
          height: bar + gmMPictureShadeFade,
          width: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [strong, strong, shade.withValues(alpha: 0)],
                stops: [0, bar / (bar + gmMPictureShadeFade), 1],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
