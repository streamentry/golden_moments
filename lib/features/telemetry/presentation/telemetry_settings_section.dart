import 'package:golden_moments/design_system.dart';
import 'package:golden_moments/features/telemetry/app_telemetry.dart';
import 'package:golden_moments/features/telemetry/presentation/telemetry_consent_tile.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The heading, a plain explanation and the "Share anonymous usage statistics"
/// switch, in the app language.
///
/// Shown on the Help and privacy page and in the guide sheet, so the choice is
/// never more than a couple of taps from Home. Draws nothing where there is no
/// telemetry (a build without an endpoint and key, the web, desktop) or where
/// no [AppTelemetry] is provided, so a screen can include it unconditionally.
class TelemetrySettingsSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final telemetry = context.watch<AppTelemetry?>();
    if (telemetry == null || !telemetry.isAvailable) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: gmSpaceLg),
        Semantics(
          header: true,
          child: Text(
            l10n.telemetryHeading,
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: gmSpaceSm),
        Text(l10n.telemetryExplain, style: theme.textTheme.bodyLarge),
        const SizedBox(height: gmSpaceSm),
        TelemetryConsentTile(
          title: l10n.telemetrySwitchTitle,
          subtitle: l10n.telemetrySwitchSubtitle,
        ),
      ],
    );
  }
}
