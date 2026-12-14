import 'package:flutter/foundation.dart';
import 'package:runlumi_telemetry/runlumi_telemetry.dart';

/// The Android `applicationId` in android/app/build.gradle, lowercase. The
/// flavor suffix is left out on purpose: staging is its own environment.
const String androidAppId = 'com.mindfulness.golden_moments';

/// The iOS bundle identifier of the Runner target, lowercase.
const String iosAppId = 'com.mindfulness.goldenmoments';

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

/// The stable application id for [platform], matching its store identity.
String telemetryAppId(TelemetryPlatform platform) => switch (platform) {
  TelemetryPlatform.android => androidAppId,
  TelemetryPlatform.ios => iosAppId,
  _ => throw ArgumentError.value(platform, 'platform', 'not supported'),
};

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
