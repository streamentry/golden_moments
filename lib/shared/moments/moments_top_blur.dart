import 'dart:ui' as ui;

import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Blurs what lies under the status bar at the top of its box: strongest at
/// the top edge ([gmMSceneBlurSigma]) and easing to nothing just below the
/// status bar (its height times [gmMSceneBlurReach]), in [gmMSceneBlurBands]
/// steps. Where there is no status bar it blurs nothing. It sits
/// over a scene picture, under the status bar; nothing that carries text is
/// blurred. It takes no taps and says nothing to screen readers.
class MomentsTopBlur extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final reach = MediaQuery.paddingOf(context).top * gmMSceneBlurReach;
    if (reach <= 0) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        // No LayoutBuilder: it may sit inside an IntrinsicHeight
        // (MomentsSceneLayout).
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 1,
          child: SizedBox(
            height: reach,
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
      ),
    );
  }
}

/// The blur of band [index] (0 at the top): from [gmMSceneBlurSigma] down
/// towards nothing, in even steps.
double momentsTopBlurSigma(int index) =>
    gmMSceneBlurSigma * (gmMSceneBlurBands - index) / gmMSceneBlurBands;
