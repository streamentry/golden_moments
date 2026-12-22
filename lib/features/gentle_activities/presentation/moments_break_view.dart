import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/home/presentation/moments_home_view.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:golden_moments/shared/moments/moments.dart';
import 'package:material_ui/material_ui.dart';

/// The Moments "Take a break" screen (`GM_REDESIGN`).
///
/// A calm scene, "Let's rest a while.", Carry on and Go to home. No warning,
/// no timer and nothing is lost. "Your place is saved." is shown only when
/// [saved] is true, that is when the unfinished board was really written.
/// The caller wraps it in the player theme and owns the navigation.
class MomentsBreakView extends StatelessWidget {
  const new({
    required this.saved,
    required this.onCarryOn,
    required this.onGoHome,
    super.key,
  });

  /// Whether the unfinished board was saved before the break.
  final bool saved;
  final VoidCallback onCarryOn;
  final VoidCallback onGoHome;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // A dedicated break scene comes with the content work.
    return MomentsSceneLayout(
      scene: momentsHomeScene,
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
        if (saved) ...[
          const SizedBox(height: gmMStackTight),
          MomentsCappedText(
            l10n.momentsBreakSaved,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            cap: gmMCapBody,
          ),
        ],
        const SizedBox(height: gmMSheetInset),
        MomentsPrimaryButton(label: l10n.momentsCarryOn, onTap: onCarryOn),
        const SizedBox(height: gmMBoxInset),
        MomentsOutlineButton(label: l10n.momentsGoHome, onTap: onGoHome),
      ],
    );
  }
}
