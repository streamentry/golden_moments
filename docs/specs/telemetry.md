<!-- cspell:ignore runlumi xcprivacy pbxproj plist pointycastle -->
# Optional usage telemetry (opt-in, off by default)

Status: built, not switched on. No build in this repository is configured with
an endpoint or key, the settings switch is not mounted in any screen, and the
default answer is no.

The owner asked for this on 2026-12-14. `AGENTS.md` asks for a documented
privacy and product decision before any new telemetry; the owner still has to
record that decision. This page describes what was built, not the approval. It
does not change any privacy statement elsewhere in the repository.

## What it does

Code: `lib/features/telemetry/`. The client is the vendored package
`packages/runlumi_telemetry` (source: RunLumi/telemetry `sdk/dart`). It posts
AES-256-GCM encrypted batches to `POST /v1/ingest` on the factory telemetry
service. There is no account and no per-user token.

Only after the person turns it on, it sends these events and nothing else:

| Event | When | Properties |
| --- | --- | --- |
| `first_open` | First time on after opting in (new random install id) | none |
| `session_start` | App comes to the front | none |
| `session_end` | App goes behind | `duration_seconds` |
| `active_day` | A visit crosses UTC midnight (checked once a minute) | none |
| `telemetry_queue_loss` | Unsent events were dropped (age, size or server refusal) | `dropped_count` |

Each event carries a random event id, a random install id, a random session id,
the time, the app id, `production`, `staging` or `development`, the platform
(`android` or `ios`), the app version and build, the language code, and the SDK
version. The service adds a country from the request location.

It never sends anything about activities, pictures, photos, notes, names,
scores, reminders, settings or anything typed or chosen. `AppTelemetry` has no
event method, so no screen can add one, and the SDK drops any property that is
not on its own allowlist. `test/features/telemetry/telemetry_privacy_guard_test.dart`
fails if other code calls `.track(` or if telemetry code imports a feature.

## How it is switched on

Three `--dart-define` values at build time. Missing or malformed means no
client, no stored data and no network, silently.

```sh
flutter build apk --dart-define=TELEMETRY_ENDPOINT=https://telemetry.runlumi.app \
  --dart-define=TELEMETRY_KEY=<ingestion key> --dart-define=TELEMETRY_KID=v1
```

- The key is the shared ingestion key, not the operator token. It can be
  extracted from the app, so it does not prove who sent an event. Never commit
  it.
- Only the iOS and Android apps are covered. The browser and desktop catalog
  never start it.
- App ids: Android `com.mindfulness.golden_moments`, iOS `com.mindfulness.goldenmoments` (lowercase, from `android/app/build.gradle` and the Runner target; a
  test keeps them in step). They differ, so the service shows two apps.
- Debug builds and the `development` flavor report as `development`, the
  `staging` flavor as `staging`; only release builds without a flavor report as
  `production`.

## Consent and opt-out

- The answer is stored on the phone as `gm.telemetry.consent.v1` and is no until
  the person says yes. A failed save keeps it off.
- Turning it off drops unsent events, forgets the install id, cancels any
  request in flight and stops everything, at once. Turning it on again starts a
  new install id that cannot be linked to the old one.
- Data already sent stays on the service. The operator can delete one install
  with `POST /v1/delete-install`, which needs the install id, so support needs
  a way for a person to read it; none exists in the app yet.

## The switch is not mounted

`TelemetryConsentTile` (a `SwitchListTile` like the comfort switches) exists and
is tested, but no screen shows it. Its words are passed in by the caller so no
untranslated text lives in the widget. To mount it, the owner must first decide
the wording, put it in every language `AGENTS.md` requires (all codes in
`docs/languages.csv`), and reconcile the statements below. Candidate place: the
comfort settings sheet next to the contrast switch, or the Help and privacy
page.

## What has to change before a build with a key can ship

1. Android: add `<uses-permission android:name="android.permission.INTERNET"/>`
   to `android/app/src/main/AndroidManifest.xml`. Only the debug and profile
   manifests have it today, so a release build cannot reach the network and
   telemetry would silently do nothing. This also changes the permissions Google
   Play shows. Not added here, because `AGENTS.md` bars new permissions without
   approval.
2. iOS: no App Transport Security change is needed (HTTPS). Update
   `ios/Runner/PrivacyInfo.xcprivacy`: `NSPrivacyCollectedDataTypes` is empty
   today and would need entries for the identifier and usage data sent, and
   `tests/test_privacy_manifest.py` asserts it stays empty.
3. Store privacy labels: the Apple App Privacy label ("Data Not Collected") and
   Google Play Data safety ("No data collected") in
   `docs/legal/app-review-gates.md` no longer hold for a build that has a key
   and a person who opted in.
4. Privacy policy and in-app text (below), and the Python guards that encode the
   old claim (`tests/test_network_boundary.py`, `tests/test_privacy_manifest.py`).
   They pass today only because the network code is in `packages/`, outside
   `lib/`, which they scan.
5. Native check of a signed build, and a real device run of the pilot checks in
   RunLumi/telemetry `sdk/NATIVE.md` (discovery, dedupe, offline recovery,
   background, opt-out). Not done here.

## Statements that say there is no network, account or telemetry

Not edited. Each needs a decision. Line numbers are for this commit. Translated
copies of the app strings live in the other `lib/l10n/arb/app_*.arb` files, and
of the store text in `metadata/i18n/`.

**Shipped in the app (English; each also has translations)**

- `lib/l10n/arb/app_en.arb` lines 268 (`photosPrivacyNote`: no account or family-sync server), 325, 563, 721 (`helpWorksOffline`), 741 (`helpPhotosChoose`), 749, 773 (`helpReachEmail`: nothing is sent automatically), 881 (`legalPrivacyPolicyDescription`), 1575 (`todayNotesPrivacy`: nothing is sent to us)
- `lib/features/gentle_activities/presentation/help_privacy_page.dart` (renders the Help and privacy text above)
- Code comments that state the rule: `lib/features/habits/presentation/habits_page.dart` 13, 71; `lib/shared/rating/review_request.dart` 34, 116; `lib/shared/utils/support_info.dart` 9; `lib/shared/sharing/share_invitation.dart` 37; `lib/shared/native/gm_native.dart` 9; `lib/features/today/data/today_notes.dart` 164

**Store listing**

- `metadata/app-store.en-US.json` 8, 9; `metadata/en-US/description.txt` 15; `metadata/en-US/promotional_text.txt` 1; `metadata/google-play.en-US.json` 5; `metadata/google-play/en-US/full_description.txt` 15; and the 115 locale files in `metadata/i18n/`

**Platform files**

- `android/app/src/main/AndroidManifest.xml` (no INTERNET permission)
- `ios/Runner/PrivacyInfo.xcprivacy` (no collected data)

**Privacy policy and site**

- `site/src/pages/app-privacy.astro` (the app policy; 82 to 96 on network connections and "the app does not" use analytics)
- `site/src/pages/llms.txt.ts` 88 (app policy summary for crawlers)
- The website policy `site/src/pages/privacy.astro` is about the website (Google Analytics) and is not changed by this work, but it should link or point to the app policy once that is reconciled
- `site/src/content/guides/caregiving/choosing-apps-and-games.md` 109, 111, 123, 168

**Repository documents and tests that state or enforce it**

- `AGENTS.md` 50, 63 (no new telemetry without a documented decision)
- `README.md` 3, 32; `DESIGN.md` 346, 351, 590, 591
- `WORKBOARD.md` 14, 202, 244, 323 to 335 (maintainer decision of 2026-11-07 that the app stays free of analytics)
- `docs/specs/wellbeing.md` 37, 38, 49 (local only, no network request, telemetry or analytics)
- `docs/specs/senior-first/reliability-privacy.md` 23; `docs/specs/offline-photos.md` 33, 35
- `docs/release/network-privacy-audit.md` 12 to 16, 30, 35
- `docs/legal/app-review-gates.md` 34, 35, 49, 50, 88
- `docs/ios-publish.md` 329; `docs/retention/nudges.md` 6, 133, 176
- `tests/test_network_boundary.py`, `tests/test_privacy_manifest.py` 19 to 27
- `integration_test/journeys/help_and_privacy.dart` 8, 24; `integration_test/README.md` 5, 30; `TEST_SUMMARY.md` 95, 139

All other mentions found by a keyword search (file: lines), including website
analytics text, planning documents and tests. Some are about the website or
about older versions and may not need to change.

```text
AGENTS.md: 50,63
DESIGN.md: 346,351,590,591
README.md: 3,7,32
TEST_SUMMARY.md: 95,139,144
WORKBOARD.md: 14,45,71,90,94,133,202,244,323,325,326,327,335
```
