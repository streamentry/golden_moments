import 'package:flutter/services.dart';
import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/high_contrast_setting.dart';
import 'package:golden_moments/features/home/presentation/moments_home_picture.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The Golden Moments mark shown above the name on the loading screen.
const momentsMark = AssetImage('assets/images/moments/mark.png');

/// The loading screen of the Moments redesign (`GM_REDESIGN`): the Home
/// scene, the mark, the name, one short line and three pulsing dots, docked
/// at the bottom centre. Shown from app start until Home is ready; it never
/// delays Home. No spinner, no percentage, no countdown.
///
/// The scene uses the same image, fit and alignment as Home, so when Home
/// rises over it nothing jumps.
class MomentsLoadingView extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final highContrast = context.watch<HighContrastSetting?>()?.enabled;
    return Theme(
      data: gmBuildMomentsTheme(
        highContrast: highContrast ?? false,
        area: GmMomentsArea.player,
      ),
      child: Builder(builder: _buildScreen),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final form = MomentsFormFactor.from(context);
    final (markSize, nameBottom) = switch (form) {
      MomentsFormFactor.phone => (
        gmMLoadingMarkPhone,
        gmMLoadingNameBottomPhone,
      ),
      MomentsFormFactor.tabletPortrait => (
        gmMLoadingMarkTabletPortrait,
        gmMLoadingNameBottomTabletPortrait,
      ),
      MomentsFormFactor.tabletLandscape => (
        gmMLoadingMarkTabletLandscape,
        gmMLoadingNameBottomTabletLandscape,
      ),
    };
    final displayStyle = theme.textTheme.displaySmall?.copyWith(
      color: scheme.onSurface,
      fontSize: form.isTablet ? gmMTabletDisplaySize : null,
    );
    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
      fontSize: form.isTablet ? gmMTabletBodySize : null,
    );

    // Light status bar over the picture, as on the native launch screen,
    // so it does not flip from white to black when Flutter takes over.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: scheme.surfaceContainerLowest,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Exactly Home's picture, fading into the same green.
            MomentsHomePicture(
              picture: const MomentsSceneImage(
                image: momentsHomeScene,
                alignment: Alignment.topCenter,
                // The column below has the dots.
                placeholderDots: false,
              ),
              fadeAlphas: gmMLoadingFadeAlphas,
              coverStops: form.isLandscape
                  ? gmMLoadingFadeStopsLandscape
                  : gmMLoadingFadeStops,
              coverAlphas: form.isLandscape
                  ? gmMLoadingFadeAlphasLandscape
                  : gmMLoadingFadeAlphas,
            ),
            // The bottom of the name is pinned where the native launch screen
            // puts it; the line and the dots hang below it, so the mark and the
            // name never move when this screen takes over.
            Semantics(
              container: true,
              label: '${l10n.appTitle}. ${l10n.momentsLoadingLine}.',
              child: ExcludeSemantics(
                child: LayoutBuilder(
                  builder: (context, box) => Stack(
                    children: [
                      Positioned(
                        left: gmMSheetInset,
                        right: gmMSheetInset,
                        bottom: nameBottom,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image(
                              image: momentsMark,
                              width: markSize,
                              height: markSize,
                            ),
                            const SizedBox(height: gmMBoxInset),
                            MomentsCappedText(
                              l10n.appTitle,
                              style: displayStyle,
                              cap: gmMCapDisplay,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: gmMSheetInset,
                        right: gmMSheetInset,
                        top: box.maxHeight - nameBottom + gmMStackTight,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            MomentsCappedText(
                              l10n.momentsLoadingLine,
                              style: bodyStyle,
                              cap: gmMCapBody,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 2 * gmMBoxInset),
                            const MomentsPulseDots(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
