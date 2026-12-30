# Telemetry setup

<!-- cspell:ignore xcprivacy -->


Read the [spec](../specs/telemetry.md) and the canonical guide
https://github.com/RunLumi/telemetry/blob/main/docs/ADOPTING.md first.

1. **Policy.** On by default on iOS and Android in a build with the config, with
   the switch "Share anonymous usage statistics" (Help and privacy, and the Home
   guide). No config: no client, storage or switch. Web and desktop never start
   it. Send only `first_open`, `session_start`, `session_end`, `active_day` and
   `telemetry_queue_loss`, never content, health or anything a person writes or
   chooses. Off wipes the queue and install id and stays off. Any other event,
   property, permission, SDK or data needs owner approval and a spec update.
2. **Wiring (done; keep it intact).** The client is the vendored Dart package
   `packages/runlumi_telemetry`, used only through `lib/features/telemetry/` and
   mounted in `lib/bootstrap.dart`. `AppTelemetry` has no event method. One app id
   for both platforms, `com.mindfulness.goldenmoments`, with a platform field;
   not the Android application id. Android declares only `INTERNET`.
   `ios/Runner/PrivacyInfo.xcprivacy` lists Product Interaction, Device ID and Coarse Location,
   not linked, no tracking.
3. **Build config.** A release needs `TELEMETRY_ENDPOINT` (https base URL, no
   path), `TELEMETRY_KEY` (43 base64url characters) and `TELEMETRY_KID` (for
   example `v1`) exported in the owner's shell. If one is missing, stop and ask.
   Build only with `scripts/release_build.sh android|ipa|ios-config`, plus
   `--build-name` and `--build-number`. It checks the values without printing
   them and passes them in a 0600 temp file deleted on exit. Releases are local;
   there is no release workflow. A Gradle check (`android/app/build.gradle`) and
   the Xcode Run Script phase (Release) fail a build without the config.
   `GM_ALLOW_RELEASE_WITHOUT_TELEMETRY=1` is only for an intentional silent build.
4. **App strings.** Edit `lib/l10n/arb/app_en.arb`, then every shipped ARB: 118
   files, of which `pt` and `zh` hold two strings and fall back to English. The
   registry `docs/languages.csv` has 185 codes, and 72 have no app file. The
   coverage gate wants a changed string in all 185 codes unless its key is in
   `partial_coverage_keys` of `docs/app-translation-coverage-exemptions.json`
   (a reason per key). An exempt key is needed only in the 116 full locales,
   not `fallback_only_locales`. Use it for strings the app ships, not to skip
   work. Run `python3 scripts/check_arb.py lib/l10n/arb/app_<code>.arb` and
   `flutter gen-l10n`. Machine translations stay marked unreviewed.
5. **Site guides.** Changing an English guide in `site/src/content/guides/`
   needs it in `site/src/content/guides-i18n/<code>/` for every registry code and
   active site locale (189). A translation must not add numbers the English
   lacks, so write a month as its name, not a digit. `an`, `ba` and `yo` were
   added for `caregiving/choosing-apps-and-games`. With a Python environment that
   has `site/scripts/requirements-guide-check.txt` installed, run
   `python site/scripts/check-guide-coverage.py --base origin/main --head HEAD`.
6. **Store text and consent.** Listings carry an "ANONYMOUS USAGE STATISTICS"
   section in all 116 locales (`metadata/`); keep it. The owner enters the
   labels by hand: App Store "Data Not Linked to You" (Usage Data: Product
   Interaction; Identifiers: Device ID; Location: Coarse Location) and Google Play Data safety (App
   activity: App interactions; Device or other IDs; Approximate location; collected, not shared,
   encrypted in transit). Merging updates neither. First launch: the first
   events are sent when the app first comes forward, before anyone can find the
   switch, with no prompt (owner's choice). Regions that need consent before any
   send need a notice or a delayed send. Say so; it is not legal advice.
7. **Tests.**
   ```sh
   flutter test test/features/telemetry
   python3 -m unittest discover -s tests -p 'test_*.py' -v
   python3 scripts/check_app_translation_coverage.py --base origin/main --head HEAD
   python3 scripts/release_metadata.py --check
   ```
8. **Do not.** Add a second client, a `track(` call or a general event API. Put
   a real key in code, tests, logs, commits or PRs, or read the owner's key
   backups. Give previews, emulators or tests the real key. Set the allow flag to
   get a build through. Claim the mobile app sends nothing. Call telemetry done
   without saying that real devices, signed builds, a live send, store forms and
   native review of translations were not checked.
