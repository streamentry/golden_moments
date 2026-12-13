import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/gentle_activities/data/today_session.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The Moments "Take a break" screen (`GM_REDESIGN`).
///
/// A calm scene, "Having a rest.", Carry on and Go home. No warning, no
/// timer and nothing is lost. In a Today session it also says which round is
/// waiting ([round]) and offers "Start this round again" ([onStartRoundAgain]);
/// outside Today there is no line under the title and no restart. The
/// [scene] is the picture of what was being played (the round's scene or the
/// theme's cover). The caller wraps it in the player theme and owns the
/// navigation.
class MomentsBreakView extends StatelessWidget {
  const new({
    required this.scene,
    required this.onCarryOn,
    required this.onGoHome,
    super.key,
    this.round,
    this.onStartRoundAgain,
    this.foil = false,
  });

  /// A scene with sound and movement: the picture gets the foil.
  final bool foil;

  final ImageProvider scene;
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
        MomentsPrimaryButton(label: l10n.momentsCarryOn, onTap: onCarryOn),
        if (onStartRoundAgain != null) ...[
          const SizedBox(height: gmMBoxInset),
          MomentsOutlineButton(
            label: l10n.momentsStartRoundAgain,
            onTap: onStartRoundAgain,
          ),
        ],
        const SizedBox(height: gmMBoxInset),
        MomentsOutlineButton(label: l10n.momentsGoHome, onTap: onGoHome),
      ],
    );
  }
}
