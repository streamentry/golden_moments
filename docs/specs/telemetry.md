<!-- cspell:ignore runlumi xcprivacy pbxproj plist pointycastle -->
# Anonymous usage statistics (on by default, with a switch)

Status: built and mounted. A build that has the three build values sends the
statistics from the first launch on iPhone, iPad and Android, until the person
turns the switch off. A build without them sends nothing, stores nothing and
hides the switch. No release build has been made or published from this branch,
and no signed build, device run or traffic capture has been done yet.

## Decision record

**2026-12-19, the owner.** The owner asked for first-party usage telemetry
across their apps, with analytics as the goal. They chose **on by default, with
an off switch** in the app, and said to apply it to Golden Moments too. This is
the documented decision that `AGENTS.md` requires before new telemetry. It
**supersedes** the maintainer decision of 2026-11-07 (`WORKBOARD.md`) that the
app stays free of analytics. The 2026-10-18 Firebase removal stands: no
third-party analytics or crash SDK comes back, and measurement through App Store
Connect Analytics and consented diaries continues next to this.

Why this is acceptable for this app, and the limits that come with it:

- The audience includes people living with dementia and their carers. So the
  statistics are limited to lifecycle events (below), never content, never
  health, never inferred from how someone plays. The statistics are not used
  for advertising, profiling or tracking and are not shared.
- The switch is easy to find (Help and privacy, and the guide on Home), large,
  labelled for screen readers and works at 200 percent text. Turning it off is
  immediate and lasting.
- Every statement that said "nothing is sent" is rewritten (list at the end).
  Statements that stay true (no account, no ads, photos, notes and answers stay
  on the phone) are kept.

Earlier history: asked for 2026-12-14 as opt-in; built that way; this change
turns the default on and mounts the switch.

## What it does

Code: `lib/features/telemetry/`. The client is the vendored package
`packages/runlumi_telemetry` (source: RunLumi/telemetry `sdk/dart`). It posts
AES-256-GCM encrypted batches to `POST /v1/ingest` on the factory telemetry
service. There is no account and no per-user token.

While the switch is on it sends these events and nothing else:

| Event | When | Properties |
| --- | --- | --- |
| `first_open` | First time on (new random install id) | none |
| `session_start` | App comes to the front | none |
| `session_end` | App goes behind | `duration_seconds` |
| `active_day` | A visit crosses UTC midnight (checked once a minute) | none |
| `telemetry_queue_loss` | Unsent events were dropped (age, size or server refusal) | `dropped_count` |

Each event carries a random event id, a random install id, a random session id,
the time, the app id, `production`, `staging` or `development`, the platform
(`android` or `ios`), the app version and build, the language code, and the SDK
version. The service adds a country from the request location and does not
store the IP address or user agent.

It never sends anything about activities, pictures, photos, notes, names,
scores, reminders, settings or anything typed or chosen. `AppTelemetry` has no
event method, so no screen can add one, and the SDK drops any property that is
not on its own allowlist. `test/features/telemetry/telemetry_privacy_guard_test.dart`
fails if other code calls `.track(` or if telemetry code imports a feature
(only the design system and l10n are allowed for the switch's own screen text).
`tests/test_network_boundary.py` fails if any other code in `lib/` or
`packages/` uses the network or imports the client.

Retention on the service: raw events about 90 days, active days about 120 days.
Nothing already sent can be tied to a person; the operator can delete one
install with `POST /v1/delete-install` if given its install id, which a person
cannot read in the app.

## Consent: on by default, off for good

Stored on the phone as `gm.telemetry.consent.v1`.

- No stored answer means yes, but only in a configured build on iOS or Android.
  The browser and desktop catalog never start it.
- A stored `false` means no, always. An unreadable or non-boolean value means
  no (fail closed). A failed save of an off choice keeps it off for the session.
- Turning it off wipes the unsent queue (including an unsent `first_open`),
  forgets the install id, cancels requests in flight and stops everything at
  once. The client also keeps its own persistent "disabled" mark that wins over
  a later `enabled: true`, as a second layer. Turning it on again starts a new
  install id that cannot be linked to the old one.
- **First launch.** The first `first_open` and `session_start` are queued when
  the app starts and sent when it first comes to the front, before a person
  can find the switch. Turning it off afterwards deletes what is not yet sent,
  but a very quick send cannot be taken back. This is stated in the app
  policy. There is no first-launch prompt, by the owner's choice. Anyone who
  must obtain consent before any send (for example some EU, UK or other
  jurisdictions with ePrivacy-style rules for access to device storage) should
  review this; a first-run notice or a delay of the first send would be the
  fix. Not done here and not legal advice.

## The switch

`TelemetrySettingsSection` (one widget, `lib/features/telemetry/presentation/`)
shows a heading "Usage statistics", a short explanation and
`TelemetryConsentTile` (a `SwitchListTile`, "Share anonymous usage statistics").
It is mounted in two places that reach the same state:

- Help and privacy page (`help_privacy_page.dart`), after the photos section.
- The guide sheet on Home ("Guide and privacy"), after the photo copies text.

It is hidden when there is no config (nothing to switch) and on web or desktop.
It is not in the comfort sheet, where it could be flipped by accident.
Words are passed in from the localization, so no untranslated text lives in the
widget. Tests: `test/features/telemetry/telemetry_settings_section_test.dart`
and `telemetry_consent_tile_test.dart` (48 point target, 200 percent text,
screen reader label and toggled state).

## Build values

Three values at build time. Missing or malformed means no client, no stored
data and no network, silently in debug and profile builds.

| Name | Format |
| --- | --- |
| `TELEMETRY_ENDPOINT` | Base URL, HTTPS, no path: `https://telemetry.runlumi.app` |
| `TELEMETRY_KEY` | The shared ingestion key, base64url, 32 raw bytes, 43 characters, no padding |
| `TELEMETRY_KID` | Key id, 1 to 32 characters of `A-Z a-z 0-9 _ -`, for example `v1` |

The key is the shared ingestion key, not the operator token. It can be
extracted from the app, so it does not prove who sent an event. Never commit
it. The same three names are the GitHub Actions secret names to use if a
release workflow is ever added.

**Release builds are made locally** (no release workflow exists; see
`docs/ios-publish.md` and `docs/release/publishing-with-api.md`). Use
`scripts/release_build.sh android|ipa|ios-config` with the three values exported
in the shell. It checks them without printing them, passes them to Flutter in a
private temporary file that is deleted on exit, and runs
`flutter build appbundle --release --flavor production` or
`flutter build ipa --release`. Add the usual `--build-name` and `--build-number`
after the target.

A release build that does not carry the config **fails loudly**, because
otherwise the store listing would say statistics are sent while none are:

- Android: `android/app/build.gradle` checks the Flutter `dart-defines` for
  `assemble`, `bundle` and `package` release tasks and throws.
- iOS: the Xcode "Run Script" phase exits with an error for the Release
  configuration (this includes `flutter build ipa` and Xcode archives).
- An intentional release without statistics (for example a privacy audit build)
  sets `GM_ALLOW_RELEASE_WITHOUT_TELEMETRY=1`.

`tests/test_release_telemetry_guard.py` runs the script with fake input and pins
both native guards. Checked by hand: an Android release build without the
values stopped with the error; the iOS script logic was run with fake inputs.
An iOS archive was not built.

## App id and environments

One app id across both platforms: **`com.mindfulness.goldenmoments`** (the iOS
bundle id; the Android application id is `com.mindfulness.golden_moments`,
which differs only by an underscore). The platform is its own field on every
event, so the service can still split by platform, and one id keeps the daily
and total app creation caps (100 new app and environment pairs per day, 1000
in total) and the dashboard simple. A test keeps the id equal to the iOS bundle
id and the Android id.

Environments: `production` (release builds without a flavor, and the
`production` flavor), `staging` (the `staging` flavor) and `development` (debug
builds and the `development` flavor). That is at most three app and environment
pairs, of which only `production` is created by a store build; the others
appear only if someone runs those builds with a key. With two ids it would be six.

## Platform and store declarations

- **Android permission.** `INTERNET` is declared in the main manifest. It is the
  only permission added. No `ACCESS_NETWORK_STATE`, no advertising id, no
  location, contacts or storage permission. Google Play shows "full network
  access". `tests/test_network_boundary.py` pins that INTERNET is the only
  permission. Decision: approved with this record, for the statistics only.
- **iOS privacy manifest.** `PrivacyInfo.xcprivacy` now lists three collected data
  types, each not linked to the person, not used for tracking, purpose
  Analytics: Product Interaction, Device ID (the random install id) and Coarse
  Location (the service stores the country of a request; owner, 2026-12-25). The
  app itself never reads a location and asks for no location permission.
  `NSPrivacyTracking` stays false with no tracking domains.
  `tests/test_privacy_manifest.py` pins it. No App Transport Security change
  (HTTPS).
- **App Store label:** "Data Not Linked to You": Usage Data (Product
  Interaction), Identifiers (Device ID) and Location (Coarse Location). **Google Play Data safety:** App
  activity: App interactions, Device or other IDs, and Approximate location; collected, not shared,
  encrypted in transit, and the person can ask to turn collection off in the
  app (it is on by default, not required). These need to be entered in App
  Store Connect and Play Console by hand before the next release; the merge does
  not update them. See `docs/legal/app-review-gates.md`.

## Statements that changed

Rewritten in every locale, for example the English text "Sends anonymous usage
statistics (app opens and how long you use the app) to our own server. Not
linked to you, not used for tracking, and it never includes anything you write
or choose in the app. Turn it off in Help and privacy."

- App strings: `helpReachEmail` (the last sentence was "Nothing is sent
  automatically"), `todayNotesPrivacy`, `legalPrivacyPolicyDescription`, and new
  `telemetryHeading`, `telemetrySwitchTitle`, `telemetrySwitchSubtitle`,
  `telemetryExplain` in all 116 ARB files. English is the source. The other 115
  locales are machine translations marked unreviewed, as in the rest of the
  app; none has been read by a native speaker.
- Left as they were because they are still true: photo strings that say the app
  has no account or photo-sync server and keeps photo copies on the device
  (`photosPrivacyNote`, `photosOptionsIntro`, `homeGuidePhotoCopies`,
  `helpWorksOffline`, `helpPhotosChoose`, `helpPhotosLibrary`, `legalNoAccount`).
- Store listing: a section "ANONYMOUS USAGE STATISTICS" added to the App Store
  and Google Play descriptions in all 116 locales (`metadata/`), and one sentence
  added to the release notes. "No account needed." in the promotional text stays
  true.
- Site: the app privacy policy (`site/src/pages/app-privacy.astro`, new section,
  dated 2026-12-19), `llms.txt`, and the caregiving guide
  `choosing-apps-and-games` in English and all its translations (the App Store
  label sentence).
- Documents: `AGENTS.md`, `WORKBOARD.md`, `README.md`, `DESIGN.md`,
  `docs/specs/wellbeing.md`, `docs/specs/senior-first/reliability-privacy.md`,
  `docs/specs/offline-photos.md`, `docs/release/network-privacy-audit.md`,
  `docs/legal/app-review-gates.md`, `docs/ios-publish.md`,
  `docs/retention/nudges.md`, `docs/plan/measurement.md`,
  `docs/specs/release-status.json`, and the Python guards.

Not changed on purpose: the website privacy notice (`site/src/pages/privacy.astro`)
is about the website (Google Analytics) and says so; the site's own
"Nothing is sent to us" text for the Today notes tool is about the web tool and
is still true.

## Still to do (not done here)

1. A signed iOS archive and Android bundle with real values, installed on real
   devices, and the pilot checks in RunLumi/telemetry `sdk/NATIVE.md`
   (discovery, dedupe, offline recovery, background, opt-out), plus a traffic
   capture showing only the telemetry host and no content.
2. Enter the App Store privacy label and Google Play Data safety answers above.
3. Native-speaker review of the 115 machine translations (the new strings and
   the store section), and a visual check of long translations in the switch row
   at large text sizes. Some translations are much longer than English.
4. Decide on a first-run notice or a delayed first send for regions that need
   consent before any send (see Consent above).
5. A way for a person to read their install id for a deletion request, if wanted.
