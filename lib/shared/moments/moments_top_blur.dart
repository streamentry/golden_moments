import 'dart:ui' as ui;

import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Blurs what lies under the top [extent] (a share of its own height) of
/// its box: strongest at the top edge ([gmMSceneBlurSigma]) and easing to
/// nothing at the bottom of the band, in [gmMSceneBlurBands] steps. It sits
/// over a scene picture, under the status bar; nothing that carries text is
/// blurred. It takes no taps and says nothing to screen readers.
class MomentsTopBlur extends StatelessWidget {
  const new({required this.extent, super.key});

  /// How far down the blur reaches, as a share of the box height (0–1).
  final double extent;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        // Fractions, not a LayoutBuilder: it may sit inside an
        // IntrinsicHeight (MomentsSceneLayout).
        child: FractionallySizedBox(
          heightFactor: extent,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < gmMSceneBlurBands; i++)
                Expanded(
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(
                        sigmaX: momentsTopBlurSigma(i),
                        sigmaY: momentsTopBlurSigma(i),
                        tileMode: TileMode.clamp,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The blur of band [index] (0 at the top): from [gmMSceneBlurSigma] down
/// towards nothing, in even steps.
double momentsTopBlurSigma(int index) =>
    gmMSceneBlurSigma * (gmMSceneBlurBands - index) / gmMSceneBlurBands;
