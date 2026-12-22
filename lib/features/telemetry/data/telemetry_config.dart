import 'package:flutter/foundation.dart';
import 'package:runlumi_telemetry/runlumi_telemetry.dart';

/// Where usage counts would go, read from `--dart-define` at build time.
///
/// Nothing is configured in the repository. A build without the three values
/// has no telemetry at all: no client, no storage, no network. The key is the
/// shared ingestion key, which the service documents as extractable; it never
/// proves who sent an event. Never put the operator token here.
@immutable
class TelemetryConfig {
  const new({required this.endpoint, required this.key, required this.kid});

  /// The values given to this build with `--dart-define`.
  static const TelemetryConfig fromBuild = TelemetryConfig(
    endpoint: String.fromEnvironment('TELEMETRY_ENDPOINT'),
    key: String.fromEnvironment('TELEMETRY_KEY'),
    kid: String.fromEnvironment('TELEMETRY_KID', defaultValue: defaultKid),
  );

  static const String defaultKid = 'v1';

  static final RegExp _kidPattern = RegExp(r'^[A-Za-z0-9_-]{1,32}$');

  /// Base URL of the telemetry service. Must be HTTPS.
  final String endpoint;

  /// Base64url encoded 32 byte ingestion key.
  final String key;

  /// Key id that selects the matching key on the service.
  final String kid;

  /// True only when all three values are present and well formed.
  bool get isUsable {
    final uri = Uri.tryParse(endpoint);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return false;
    }
    if (!_kidPattern.hasMatch(kid)) return false;
    try {
      return TelemetryWire.base64UrlDecode(key).length == 32;
    } on TelemetryWireException {
      return false;
    }
  }
}
