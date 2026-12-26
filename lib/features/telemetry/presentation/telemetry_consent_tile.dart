import 'dart:async';

import 'package:golden_moments/features/telemetry/app_telemetry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The one switch for anonymous usage statistics. On from the first launch of
/// a configured build; turning it off wipes what was not yet sent and the
/// install id, and keeps it off.
///
/// The caller supplies [title] and [subtitle] so no untranslated text lives
/// here; see `TelemetrySettingsSection` for the translated version that the
/// Help and privacy page and the guide sheet show. Shows nothing in builds
/// where telemetry is unavailable (no endpoint and key, web, desktop). A
/// [SwitchListTile] like the comfort switches: the whole row is the target.
class TelemetryConsentTile extends StatelessWidget {
  const new({required this.title, required this.subtitle, super.key});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final telemetry = context.watch<AppTelemetry>();
    if (!telemetry.isAvailable) return const SizedBox.shrink();
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(subtitle),
      value: telemetry.isEnabled,
      onChanged: (value) => unawaited(telemetry.setConsent(consent: value)),
    );
  }
}
