# 1.12.1 build 20 release record (iOS and Android): submitted, awaiting review

**State (2026-12-31):** submitted on both stores, not approved. Read both stores back
before saying either is live. Steps are in [publishing-with-api.md](publishing-with-api.md).

## Content

- First store release with the usage statistics config compiled in, on both platforms.
  Details are in [telemetry](../specs/telemetry.md).
- Android uses the same new logo as iOS (adaptive icon, splash, old icon files, Play
  listing icon).
- Release notes and a statistics section in the descriptions of all listing locales;
  translations are machine-made and unreviewed. Live names and subtitles were kept.
- PR 419 (`release/1.12.1`) and PR 420 (Gradle 9.5.0, Android Gradle Plugin 9.3.1 and
  Kotlin 2.4.20, which Flutter 3.50.3 needs).
- iOS keeps the Moments interface; Android keeps the earlier one.

## Checks

- On `bec00ea8` (same tree as the merge `5afe41d6`): 2,370 Flutter tests passed and
  71 skipped; 115 telemetry and carer page tests passed and 1 skipped with
  `GM_REDESIGN=true`; all 8 CI checks passed.
- PR 420 changes only `android/` build files: all 8 CI checks and 199 Python tests
  passed. The full Flutter tests were not run again locally.
- A release APK with the same code and dummy statistics values opened on a Pixel 8
  emulator: splash, launcher icon, first screen, a matching board and the menu showed,
  with no crash in the log.
- Banners looked right in App Store Connect Preview (English) on iPhone and iPad, in
  light and dark. Not every combination of page, orientation and mode was opened.

## iOS

- Version 1.12.1 (build 20), bundle `com.mindfulness.goldenmoments`, built from merge
  `5afe41d6` with manual signing set only in that worktree (team `7MBXZKYSY4`, profile
  `Golden Moments App Store 2026-10-18`).
- IPA SHA-256 `a8d4b8c4306676b08b17c44d95eea5b9d3fe72a1849ec2fbcf3287ca50ce2cb9`.
  `codesign --verify --deep --strict` passed. The app contains the statistics config, and
  its privacy manifest lists Product Interaction, Device ID and Coarse Location, not used
  for tracking.
- `altool --validate-app` and `--upload-app` reported no errors; build
  `63efad97-c3ac-4f1e-abdb-0a4cf9b7cf1b` processed `VALID`.
- App Store version `90d8c26a-6e66-4ad5-9be7-43d85bbc33e3`, release automatic after
  approval, 34 localizations. Review submission `69f7260c-44fc-495d-89b9-9b5514e08c74`:
  `WAITING_FOR_REVIEW`. 1.12.0 (19) was live before this.
- First version with both banners ([sources](../../metadata/creative-assets/README.md)).

## Android

- Version 1.12.1 (version code 20), package `com.mindfulness.golden_moments`, built from
  the PR 420 code (merge `fb6dfeec`).
- AAB SHA-256 `9af28a26cf2651a5ef730087e9540b72a7293de0a5cad9d58ca2e6ff82ea85b8`; Play
  reported the same hash. Signer is the registered upload certificate.
- Production track release `1.12.1 (20)`, status `completed`, notes and descriptions for
  43 listing locales, new listing icon; edit `11329355433965330637` committed. 1.11.0 (15)
  was live before this.

## Store privacy answers

Published and read back on both stores: Device ID, app interactions and coarse location,
for analytics, not linked to the user, no tracking, not shared.

## Still open

Apple and Google approval; statistics arriving from the live version (runtime traffic was
not captured); physical devices; updating from an older Android version; VoiceOver and
TalkBack; native review of the translations; `medical_claims_review`. The Play feature
graphic still shows an old interface with a timer.
