import 'dart:async';

import 'package:flutter/services.dart';
import 'package:golden_moments/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

// The website that publishes the legal pages (site/ in this repository).
const _site = 'https://dementiaactivities.games/';
const legalPrivacyUrl = '${_site}app-privacy/';
const legalPrivacyChoicesUrl = '${_site}privacy-choices/';
const legalTermsUrl = '${_site}terms/';
const legalSafetyUrl = '${_site}safety/';
const legalSupportUrl = '${_site}support/';

/// Opens an address outside the app; returns whether it opened.
typedef LinkOpener = Future<bool> Function(String url);

Future<bool> launchExternalLink(String url) async {
  try {
    return await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } on Object {
    // A missing browser, offline device, or unsupported platform is okay.
    return false;
  }
}

/// Opens [url] after a tap. When it cannot open, the current screen stays
/// and a message offers the address to copy.
Future<void> openLegalLink(
  BuildContext context,
  String url, {
  LinkOpener opener = launchExternalLink,
}) async {
  final opened = await opener(url);
  if (opened || !context.mounted) return;

  final l10n = context.l10n;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(l10n.legalOpenFailed),
      action: SnackBarAction(
        label: l10n.legalCopyLink,
        onPressed: () => unawaited(Clipboard.setData(ClipboardData(text: url))),
      ),
    ),
  );
}
