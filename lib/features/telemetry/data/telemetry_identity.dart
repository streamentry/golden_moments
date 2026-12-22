import 'package:flutter/foundation.dart';
import 'package:runlumi_telemetry/runlumi_telemetry.dart';

/// The one application id both phone apps report under.
///
/// It is the iOS bundle identifier of the Runner target, lowercase. Android's
/// `applicationId` (`com.mindfulness.golden_moments`) is not used on purpose:
/// every event already carries its platform, so one id gives one combined
/// audience with a split by platform, and it uses one of the service's limited
/// app slots instead of two. The flavor suffix is left out too: staging is its
/// own environment.
const String telemetryAppId = 'com.mindfulness.goldenmoments';

/// The platform telemetry runs on, or null where it never runs.
///
/// Only the phone apps are covered. The browser and desktop catalog keep the
/// "no network" behavior they have today, so they are never wired up.
TelemetryPlatform? telemetryPlatform(
  TargetPlatform platform, {
  required bool isWeb,
}) {
  if (isWeb) return null;
  return switch (platform) {
    TargetPlatform.android => TelemetryPlatform.android,
    TargetPlatform.iOS => TelemetryPlatform.ios,
    _ => null,
  };
}

/// Maps the build to a service environment so test builds never mix into
/// production counts. [flavor] is Flutter's `appFlavor` (`--flavor`).
TelemetryEnvironment telemetryEnvironment({
  required String? flavor,
  required bool isDebug,
}) {
  if (flavor == 'staging') return TelemetryEnvironment.staging;
  if (flavor == 'development' || isDebug) {
    return TelemetryEnvironment.development;
  }
  return TelemetryEnvironment.production;
}

/// Splits `1.11.0+15` into the version and the build number, because the
/// service accepts only letters, digits, `.`, `_` and `-`.
({String version, String? build}) splitAppVersion(String full) {
  final plus = full.indexOf('+');
  if (plus < 0) return (version: full, build: null);
  final build = full.substring(plus + 1);
  return (
    version: full.substring(0, plus),
    build: build.isEmpty ? null : build,
  );
}
