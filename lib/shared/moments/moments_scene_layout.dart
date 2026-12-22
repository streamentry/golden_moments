import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/shared/moments/moments_icon.dart';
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
    this.onBack,
    this.backLabel,
    this.cornerActions = const [],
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
  final VoidCallback? onBack;
  final String? backLabel;

  /// Widgets stacked, in order from the top, at the picture's bottom-end
  /// corner.
  final List<Widget> cornerActions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final topInset = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: LayoutBuilder(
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
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _picture(),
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
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      gmMSheetInset,
                      gmMSheetInset,
                      gmMSheetInset,
                      gmMSheetInset + bottomInset,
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
      ),
    );
  }

  Widget _picture() {
    final picture = DecoratedBox(
      decoration: BoxDecoration(
        color: sceneBackground,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(gmMRadiusSheet),
        ),
        image: DecorationImage(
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
