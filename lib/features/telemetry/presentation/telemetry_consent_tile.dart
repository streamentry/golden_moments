import 'dart:async';

import 'package:flutter/material.dart';
import 'package:golden_moments/features/telemetry/app_telemetry.dart';
import 'package:provider/provider.dart';

/// The one switch for anonymous usage counts. Off until the person turns it on.
///
/// NOT mounted anywhere yet. Mounting it is a product and privacy decision:
/// the Help and privacy text, store listing and privacy label must change
/// first, and its words must exist in every app language (AGENTS.md). The
/// caller supplies [title] and [subtitle] so no untranslated text lives here.
/// Shows nothing in builds where telemetry is unavailable. Place it where the
/// comfort switches are, as a [SwitchListTile] like theirs.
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
