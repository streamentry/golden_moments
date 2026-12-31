# Network and privacy boundary audit (GM-028)

Date: 2026-10-18; updated 2026-12-19 for the anonymous usage statistics (see the section at the end and [telemetry](../specs/telemetry.md)). The table below describes the 2026-10-18 source and is annotated where 2026-12-19 changed it. Scope: source and manifests at the commit that adds this file. **This is a static review, not a runtime traffic capture and not the native-build audit.** The `privacy_and_sdk_audit` release gate stays `pending`. Behavior of a built binary can differ from source, so no claim below extends to what an installed app transmits.

Machine-checked guard: [`tests/test_network_boundary.py`](../../tests/test_network_boundary.py) runs in the existing Python CI job. A failure means a network-capable path changed and needs a privacy decision plus an update here.

## What the source shows

| Question | Finding | Evidence |
| --- | --- | --- |
| Does startup initialize Firebase or any backend? | No Firebase and no account backend. Since 2026-12-19 `bootstrap.dart` also creates the usage statistics client (`AppTelemetry.create()`), which does nothing in a build without config. | `test_firebase_stays_removed_everywhere_it_could_collect` |
| Do the gentle activities, photo import, annotations, sessions or preferences contain network code? | No network packages, raw sockets or Firebase references in `lib/features/gentle_activities/`, `bootstrap.dart`, `main.dart` or the native home selector. | `test_no_dart_code_opens_a_connection` |
| Is there any network code in the Dart source? | In `lib/`, no. Since 2026-12-19 the only network code is the vendored usage statistics client `packages/runlumi_telemetry` (`http`), reached only from `lib/features/telemetry/`. The legacy remote-pack downloader (HTTP client, image cache, download manager, downloads page, connectivity probe and offline indicator, about 6,900 lines that no screen could reach) was removed at the maintainer's instruction. No Dart file imports an HTTP, image-network or Firebase package, and none opens a connection. Older installs' stored files are not touched. | `test_no_dart_code_imports_a_network_package`, `test_no_dart_code_opens_a_connection`, `test_the_remote_pack_downloader_stays_removed` |
| Hard-coded URLs | Two, both user-initiated: the Play Store link in share text, and the public website base for the privacy, terms, safety and support pages, which `LegalInfoPage` opens in the external browser (`url_launcher`) only after a tap. Viewing that page makes no request. | `test_hard_coded_urls_are_known_user_initiated_links` |
| Analytics and crash reporting | No third-party analytics or crash SDK: `firebase_core`, `firebase_analytics` and `firebase_crashlytics`, the Google-services Gradle plugin, `google-services.json`, `GoogleService-Info.plist` and the collection flags were removed. First-party anonymous usage statistics exist since 2026-12-19 (below). | `test_firebase_stays_removed_everywhere_it_could_collect`, `test_only_the_telemetry_client_package_uses_the_network` |
| Sensitive permissions | iOS declares only `NSPhotoLibraryUsageDescription` (the picker); no tracking, camera, microphone, location or contacts keys. The Android main manifest requests none of camera, microphone, location, contacts, media-read or notification permissions, and since 2026-12-19 only `INTERNET`, for the usage statistics. | same tests, `test_android_manifest_requests_no_sensitive_access` |

## What this does not establish

1. **Firebase is removed from source and from the iOS build inputs.** The maintainer decided to remove it. On 2026-10-18 `ios/Podfile.lock` and the SwiftPM pins were regenerated on a Mac (Flutter 3.47.7, Xcode 27.1, CocoaPods 1.17.0): no pod remains besides Flutter, and both `Package.resolved` files were deleted because Firebase was the only remote Swift package. A `flutter build ios --release --no-codesign` of that commit embeds only `Flutter.framework` and `objective_c.framework`, its binary contains no `firebase`, Crashlytics, app-measurement or googleapis strings, the bundle identifier is unchanged and `Info.plist` declares only `NSPhotoLibraryUsageDescription`. The lock files are now guard-tested. This is a static build inspection, not a signed archive or traffic capture. Library manifests may still add `INTERNET`/network-state permissions to the **merged** Android manifest from other plugins; the merged result has not been inspected.
2. **No runtime capture.** A clean install with network observation (airplane mode and a recording proxy), backgrounding, the picker flow and every explicit external action (share sheet, legal links) has not been run. Unexplained transmission is a release blocker.
3. **OS and store transports** (photo retrieval, device backup of app data, store delivery, share destinations) are outside the app's control. The in-app guide mentions device backups and that the app does not upload copies; it does not describe the other transports, which the privacy policy must cover.
4. **iOS App Privacy answers** were published on 2026-12-31 and match the app manifest in the signed 1.12.1 archive; the plugin manifests in it were not compared. The app now has its own `PrivacyInfo.xcprivacy` (added 2026-10-19, with two usage statistics data types added 2026-12-19 and Coarse Location in 1.12.1); the release build also carries plugin privacy manifests (Flutter, share_plus, shared_preferences_foundation, url_launcher_ios, image_picker_ios).
5. **Web catalog** (`MainNavigation` on web) is a separate surface and is not covered by mobile claims.

## Remaining actions

- Build release Android/iOS and inspect the merged Android manifest and iOS privacy manifests; record the result here.
- Capture traffic on a clean install on a physical device; record device, OS, build, conditions and the observed hosts (expected: none from the app).
- Done for iOS build inputs (see item 1): lock files regenerated and the release build inspected. Still open: the same check on a signed archive. Re-adding any analytics or crash SDK needs its own privacy decision first (policy and App Privacy answers, a consent design suited to older adults and caregivers, no streaks or pressure metrics). Seven unused packages (`http`, `cached_network_image`, `disk_space_plus`, `path`, `percent_indicator`, `pool`, `web`) were removed with the downloader; build iOS and Android once to confirm the native projects regenerate cleanly.
- Update the privacy policy and App Privacy form only after the above matches.

## 1.5.0 candidate (2026-10-30)

No network path was added. `ios/Runner/AppDelegate.swift` gains a `golden_moments/native` channel for two system features: `AppStore.requestReview` (StoreKit's own rating sheet; Apple handles any submission) and local `UNCalendarNotificationTrigger` reminders, scheduled on the device and identified by the `golden-moments-reminder-` prefix. No package, SDK or Android dependency was added. The two new hard-coded URLs (`apps.apple.com/app/id6749312459`, with `?action=write-review` for the Rate link) open only after a tap or inside share text, and `tests/test_network_boundary.py` lists them. The App Privacy answer for that release was "Data Not Collected"; that answer no longer holds, see the next section.

## Anonymous usage statistics (2026-12-19)

By the owner's decision of 2026-12-19 the app sends anonymous usage statistics
(app opens, session length, active day) to `telemetry.runlumi.app`, on by
default, with a switch in Help and privacy. Record, limits and tests:
[telemetry](../specs/telemetry.md). Source-level facts, pinned by
`tests/test_network_boundary.py` and `tests/test_privacy_manifest.py`:

- The only network code is `packages/runlumi_telemetry`; only
  `lib/features/telemetry/` imports it; no other package or Dart file in `lib/`
  or `packages/` uses `http` or a socket.
- Android declares `INTERNET` and nothing else sensitive. iOS declares Product
  Interaction, Device ID and Coarse Location (the statistics service stores the
  country of a request), all not linked and not used for tracking, and still no
  tracking domains.
- Store answers: Apple "Data Not Linked to You" (Usage Data: Product
  Interaction; Identifiers: Device ID; Location: Coarse Location). Google Play Data safety:
  App activity (App interactions), Device or other IDs and Approximate location, collected, not shared, encrypted
  in transit.

Still open (not verified): a runtime traffic capture on a clean install on a
physical device showing only the telemetry host and the events listed in the
spec, with the switch on and off; and the plugin manifests in the signed archive.
Done with [1.12.1](app-store-1.12.1-build20.md): store answers published on both
stores, and the app's own privacy manifest checked in the signed archive.
