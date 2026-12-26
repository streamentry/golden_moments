import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/features/gentle_activities/presentation/moments_today_views.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The Moments "Take a break" screen (`GM_REDESIGN`).
///
/// A calm scene, "Having a rest.", Continue and Home. No warning, no timer
/// and nothing is lost. In a Today session it also says which round is
/// waiting ([round]) and offers Restart beside Home ([onStartRoundAgain]);
/// outside Today there is no line under the title and no restart. The
/// [scene] is the picture of what was being played (the round's scene or the
/// theme's cover); in a game of single pictures one of them stands there,
/// whole in its frame ([wholePicture]). The caller wraps it in the player
/// theme and owns the navigation.
class MomentsBreakView extends StatelessWidget {
  const new({
    required this.scene,
    required this.onCarryOn,
    required this.onGoHome,
    super.key,
    this.round,
    this.onStartRoundAgain,
    this.foil = false,
    this.wholePicture = false,
    this.spoken = '',
  });

  /// A scene with sound and movement: the picture gets the foil.
  final bool foil;

  final ImageProvider scene;

  /// [scene] is a single picture: shown whole in a frame, as on the picture
  /// moment (`MomentsPictureMomentView`).
  final bool wholePicture;

  /// What a screen reader says for a [wholePicture].
  final String spoken;
  final VoidCallback onCarryOn;
  final VoidCallback onGoHome;

  /// The 1-based Today round that is waiting; null outside Today.
  final int? round;

  /// Today only: restarts the current round's board.
  final VoidCallback? onStartRoundAgain;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final waiting = round;
    return MomentsSceneLayout(
      scene: scene,
      foil: foil,
      sceneBackground: wholePicture ? momentsWholePictureGround(context) : null,
      pictureArea: wholePicture
          ? MomentsOnSheet(
              active: !MomentsFormFactor.from(context).isTablet,
              child: MomentsPhotoArea(
                photo: scene,
                spoken: spoken,
                framed: true,
              ),
            )
          : null,
      children: [
        Semantics(
          header: true,
          child: MomentsCappedText(
            l10n.momentsBreakTitle,
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapDisplay,
          ),
        ),
        if (waiting != null) ...[
          const SizedBox(height: gmMStackTight),
          MomentsCappedText(
            l10n.momentsBreakRoundWaiting(waiting, todayRoundCount),
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            cap: gmMCapBody,
          ),
        ],
        const SizedBox(height: gmMSheetInset),
        MomentsPrimaryButton(
          label: l10n.momentsContinue,
          icon: GmMIcon.play,
          onTap: onCarryOn,
        ),
        const SizedBox(height: gmMBoxInset),
        MomentsButtonRow([
          if (onStartRoundAgain != null)
            MomentsRowButton(
              label: l10n.momentsRestart,
              icon: GmMIcon.restart,
              onTap: onStartRoundAgain,
            ),
          MomentsRowButton(
            label: l10n.momentsHome,
            icon: GmMIcon.home,
            onTap: onGoHome,
          ),
        ]),
      ],
    );
  }
}
