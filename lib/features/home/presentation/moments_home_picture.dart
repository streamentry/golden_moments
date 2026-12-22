import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// The picture behind Home and behind the loading screen, and the green it
/// melts into, in one place so the two screens show it alike.
///
/// On a screen taller than the picture (an iPhone) the picture is as wide as
/// the screen, at the top, and turns solid green exactly at its bottom edge:
/// what is in it is never cropped at the sides or hidden by the sheet. On
/// any other screen it covers the screen from the top.
class MomentsHomePicture extends StatelessWidget {
  const new({
    required this.picture,
    required this.fadeAlphas,
    required this.coverStops,
    required this.coverAlphas,
    super.key,
    this.over,
  });

  final Widget picture;

  /// How green the picture is at each of [gmMHomePictureFadeStops].
  final List<double> fadeAlphas;

  /// The fade when the picture covers the screen.
  final List<double> coverStops;
  final List<double> coverAlphas;

  /// Lies between the picture and its fade (the blur under the status bar).
  final Widget? over;

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.surfaceContainerLowest;
    return LayoutBuilder(
      builder: (context, screen) {
        final height = screen.maxWidth * gmMScenePictureAspect;
        final whole = height < screen.maxHeight;
        return Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: whole ? height : screen.maxHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  picture,
                  ?over,
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          for (final alpha in whole ? fadeAlphas : coverAlphas)
                            green.withValues(alpha: alpha),
                        ],
                        stops: whole ? gmMHomePictureFadeStops : coverStops,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
