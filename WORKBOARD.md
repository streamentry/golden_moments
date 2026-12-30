# Workboard

Updated 2026-12-02 (website localization and senior-first R0/R1 continuation). Scope: US English, local-first Golden Moments 1.3.0 candidate.

| Deliverable | Status |
| --- | --- |
| Canonical title/subtitle/keywords and exports | Implemented; metadata CI passed |
| Screenshot storyboard and release/claim checks | Implemented; genuine captures pending |
| Four-tile visible-picture starter | Implemented; focused Flutter tests passed, device review pending |
| Selected family photos and bounded local copies | Implemented; storage/normalization tests passed, native picker and upgrade QA pending. Round 82 explains how to make room at 24 photos; its 200% widget test is written but awaits Flutter SDK execution. |
| Shared viewing and optional prompts | Implemented; caregiver/device review pending |
| Included picture library with no download flow | 121 bundled images; local first-launch/browser and all-pack tests passed |
| Resolved dependency lockfile | Committed by SDK resolver, not hand-edited |
| Third-party analytics and crash reporting | Removed (Firebase). First-party anonymous usage statistics are on by default with a Settings switch since 2026-12-19 (see the telemetry decision below); native privacy audit pending |
| Product, architecture, safety and ASO specs | Documented |
| DESIGN.md design system applied app-wide (contrast-safe gold, 16px text floor, calm legacy game) | Implemented; automated contrast/target/text-scale tests; device review pending |
| Redesign "Moments" behind the compile flag `GM_REDESIGN` (off by default), stacked PRs #372 to #395 and #399 onwards | Implemented: player area, 48 scenes (16 with sound and movement), daily moment, history, picture library, family photos, help for carers, language search. Automated tests pass; compared with the design as rendered images; tried on iPhone 17 and iPad Pro 11 simulators. New strings are in all 116 app languages; 114 of them are machine-translated, checked by a second model and unreviewed by a native speaker (least certain: Lingala, Javanese, Sundanese, Sanskrit, Assamese, Faroese, Yiddish, Ido, Albanian, Georgian, Corsican, Latin, Aragonese, Occitan, Interlingua). The 185-language gate stays red for the codes the app has no language file for. Open: native review, a real-device pass, Android, VoiceOver, professional review of the care and helpline texts. Not merged, not released |
| Moments buttons follow one set of rules (product owner Tuấn, 2026-12-24; DESIGN.md › Button rows) | Implemented on every player and carer screen: rows never stack, exits name where they go, round Previous, dots for the round, bin on whatever removes. Widget tests on iPhone SE and iPhone 15 Pro sizes at 100, 130 and 200 % text in English, German and Vietnamese. New strings (Home, Restart, All pictures, 1 of 3) are machine-translated and unreviewed. Physical devices and VoiceOver not checked |
| Moments boards of 4 to 24 pictures, two support choices, the 183 simple pictures (product owner Tuấn, 2026-12-24; DESIGN.md › Picture pairs boards) | Implemented. The largest counts (16 on a phone, 24 on an iPad) await Hồng's confirmation. Widget tests for every count, face up and face down, on iPhone SE, iPhone 15 Pro and iPad both ways, at 100, 130 and 200 % text in English, German and Vietnamese. Eight new strings are machine-translated and unreviewed. Sizes not tried with players; physical devices, VoiceOver and Android not checked |
| Picture pairs with family photos, and 84 photo-style pictures (product owner Tuấn, 2026-12-24; DESIGN.md › Picture pairs boards) | Implemented behind `GM_REDESIGN`. The photo-style pictures are AI-generated, 5.7 MB, rights unreviewed (`docs/photo-style-image-sources.json`). Widget tests for family boards of 2, 3, 8 and 24 photos, hidden and unreadable photos, a photo lost in mid-round, and whole photo-style rounds of 4, 16 and 24. 73 new strings are machine-translated and unreviewed. Not tried with players; physical devices, VoiceOver and Android not checked |
| Daily moment is part of Look together (product owner Tuấn, 2026-12-25; DESIGN.md › Look together) | Implemented behind `GM_REDESIGN`: two activities on Home, a Today's pictures card first in Look together, one picture screen and one end for both, reminders named Today's pictures that open them directly, one Look together row in Plan my day. Days saved before keep the name Daily moment. Three new strings, and the new name in one sentence, are machine-translated and unreviewed. The theme grid with photographs is a later phase. Physical devices, VoiceOver and Android not checked |
| Theme chooser with Play again, picture styles, four-step first run (product owner Tuấn, 2026-12-25; DESIGN.md › Choosing a theme, Picture styles) | Implemented behind `GM_REDESIGN`: four themes at a time in a fixed order, one tap to a game, Which pictures? at the end of a game, a style step in the first run, a Picture styles page, Start opening the style that was chosen (2026-12-26), turned-off styles left out of every activity. Theme ids and saved boards, favorites, hidden pictures, interests and history of earlier versions keep working. Widget tests on iPhone SE, iPhone 17 and iPad both ways at 100, 130 and 200 % text in English, German and Vietnamese. 26 new strings are machine-translated and unreviewed. "The old days" follows in the next row. Physical devices, VoiceOver and Android not checked |
| The old days as a fourth picture style, style row on Choose a theme (product owner Tuấn, 2026-12-26; DESIGN.md › Choosing a theme, Picture styles) | Implemented behind `GM_REDESIGN`: 64 approved AI-generated pictures in four themes and two regions, boards up to 16 tiles, a row with the styles that are on above the theme cards, Play again always the last game in its own style, a places setting in the carer area. Data of earlier versions loads unchanged. Widget tests as in the row above; played by hand in all four styles, and with only The old days on, on iPhone 17, iPhone SE and iPad Pro 11 simulators. 53 new strings are machine-translated and unreviewed. Physical devices, VoiceOver and Android not checked |
| Three rounds of Picture pairs in every picture style (product owner Tuấn, 2026-12-26; DESIGN.md › Choosing a theme) | Implemented behind `GM_REDESIGN`: Photo-style, Simple, The old days and family photos play the three rounds of a painted scene on its screens, with other pictures in each round while there are enough. A board saved by an earlier version opens as round 1. No new strings. Unit and widget tests: different pictures, 2 and 3 family photos, 24 tiles from a small set, break and reopening in each round, an old saved board, ideas off, 200 % text. All three rounds played by hand in the four styles and with family photos on iPhone 17 and iPad Pro 11 simulators. Physical devices, VoiceOver and Android not checked |
| iOS 1.12.0+19 with the Moments redesign (product owner Tuấn, 2026-12-26) | Live on the App Store since 2026-12-26. `scripts/release_build.sh` passes `GM_REDESIGN=true` for iOS only; the compile default stays off and Android keeps the earlier interface. Exception by Tuấn on 2026-12-26 for PR #416 only: merge with `app-copy-coverage` red, because the gate wants 185 languages and the app ships 118 (as for 1.11.0); every other check must pass. This build goes out without the usage statistics key, so it sends nothing. Updating from 1.11.0 kept two family photos on a simulator; physical devices not tried |
| 1.12.1+20 with usage statistics on iOS and Android, new Android logo (owner, 2026-12-30) | Submitted on both stores on 2026-12-31, awaiting review; see the [release record](docs/release/app-store-1.12.1-build20.md). Next: read both stores back, then check that statistics arrive from 1.12.1. Physical devices not tried |
| Senior-first feature plan | Specified in docs/specs/senior-first; not newly implemented or release-approved |
| Senior-first slice 2: family-photo captions/descriptions, favorites and reversible hiding (GM-019, GM-020 partial, GM-018 failure paths) | Implemented; journey tests with real storage pass locally; no device or screen-reader evidence. Per-feature status in `release-status.json` |
| Senior-first slice 1: board first, visible exit, comfort settings on request, safe resume (GM-001/002/003/004/005/012/013/016, gentle matching screen only) | Implemented; strict analysis and the full Flutter suite pass locally and in CI for this branch (counts in the PR description and CI logs, not recorded here); no device, screen-reader or user-comprehension evidence. Per-feature status in `release-status.json` › `senior_first_features` |

PR #44 was independently merged while checks were running. That merge is not release approval. [Validation record](docs/release/validation-2026-10-18.md) distinguishes passed focused tests from remaining strict CI and native checks.

## Website: dementiaactivities.games (2026-10-25)

Astro + React + TanStack Store site in `site/`, built as static files for Cloudflare Workers Static Assets. Read [site/README.md](site/README.md) and [site/CONTENT_GUIDE.md](site/CONTENT_GUIDE.md).

| Deliverable | Status |
| --- | --- |
| 11 browser games at launch; 12 on 2026-10-31 with shadow match (picture pairs, find the same, sort together, picture puzzle, finish the saying, word search, coloring, conversation cards, photo pairs, picture bingo, calm breathing) | Implemented; logic unit tests pass; every game exercised in the built-in browser under the Workers runtime at 375px and desktop; no device, screen-reader or caregiver testing |
| Conversation Cards prompts | The picture and theme show first; a helper can show the optional question with the existing checkbox. Hidden questions are also kept out of Read aloud. Source and evidence in `docs/improvements/TRACKING.md` Round 42; live browser inspection and caregiver/person checks remain open. |
| Website Photo Pairs captions and viewing | Optional captions give selected photos screen-reader names. One photo starts in the one-at-a-time view; matching and Previous/Next controls appear only with two or more. Photos/captions remain in page memory, with no upload or save. Japanese copy now covers captions and one-photo controls; it is machine-made and unreviewed, while other locales use English fallback. See Rounds 43, 45 and 53; browser and caregiver checks remain open. |
| Website Photo Pairs setup and comfort | Before photo selection, suggest a quiet, tidy spot with good light and comfortable seating; remind helpers to choose photos the person enjoys and stop or switch if one upsets them. The point-of-use setup cue is in Round 47; translated pages use English fallback, and browser/caregiver checks remain open. |
| Website Today advice | Shows one suggestion first and keeps two alternatives in a closed disclosure. For the "nothing to do" situation, the pictured choices are Picture Pairs and the familiar-music guide. Local notes support an optional time-of-day label and a confirmed clear-all action; help numbers are marked as U.S.-based with local emergency alternatives. See Rounds 46, 48, 49, 50 and 51; browser and caregiver/person checks remain open. |
| App Today emergency and crisis wording | English help text labels 911 and 988 as U.S.-specific and provides local alternatives elsewhere; no location is inferred. Round 89; Flutter, caregiver, native-language and device checks remain pending. |
| Website guide: LGBTQ+ support in dementia care | Person-led guide on names and pronouns, privacy, chosen supporters and inclusive care-setting questions without legal or clinical claims. Round 90; translated across all 184 non-English registry codes plus five active site variants (189 routes per page); structural checks: 0 errors, 16 non-fatal metadata-width warnings. Machine translations remain unreviewed; lived-experience, care-provider, clinician and native-speaker review are open. |
| Website guide: multilingual dementia communication | Guide and updated communication-tips parent are machine translated across all 184 non-English registry codes and five additional active site variants (189 routes per page). Structural checks passed: 0 errors, 9 non-fatal metadata-width warnings; translations remain unreviewed. No multilingual reader, caregiver, clinician, interpreter or native-speaker review. Round 91. |
| Website guide language coverage gate | Round 92: CI validates changed English guides in all registry codes and active site locales; translated SEO titles allow up to 140 characters while long display widths still warn. No user-facing text changed. PR #241 merged as `f650356`; reported checks passed after rerunning the Flutter test job. The Website workflow check was not present in the retrieved run list, so hosted execution of the new gate is unverified. Historical backfill and native-speaker review remain open. |
| Website full 185-language localization | Local branch `codex/site-185-guide-tranche-92`: 118/184 non-English locales have all 80 guides structurally accepted; 3,962 guide tasks remain across 66 incomplete locales. Cherokee is 80/80. UI, games and shared-play dictionaries have 0 pending tasks. PR #318 merged into `main` at `6c34ebb`; PR #319 merged into branch49 as `59d7eb5`, not `main`. Green tranche PRs #330, #332, #334, #336, #339 and #341 are merged into their immediate parents. PR #360 merged into `main` at `49a68a4`; PR #361 merged into tranche90 at `4b9ec0a`; PR #362 merged into tranche90 at `d251a1a`. They carry 285 safety repairs across 67 locales, 26 Akan guides, 31 Bislama guide changes, 19 Avestan guides and the English-copy/commentary guard. The repair batch had 0 errors and 107 warnings; `test_agy_translate.py` passed 19 tests. Akan, Bislama and Avestan are 80/80 structurally accepted. Forty Cherokee guide paths (11 in PR #363 and 29 in tranche92) pass focused checks with 0 errors; five number-parity warnings and two long-description warnings remain. The holidays guide retains its 1–12 ordered list. PR #363 built 17,171 pages; the updated tranche92 29-guide head built 17,198 pages. `check-site` reported 0 errors and 592 warnings. `test_agy_translate.py` passed 19 tests. Node 22.14.0 is below the site's 22.22.0 minimum. All machine translations remain unreviewed; no paid route was used. PR #363 is open at head `6623e688`; its stalled `memory_lane` run was canceled and rerun on the unchanged head. Merge only after all required checks are green. PR #364 is open stacked on #363 at head `78098d09`; the checked 29-guide update is ready to push. Free-only batches and one targeted retry produced the complete Cherokee set; the retry preserved every link target. The pet-care description is 177 characters, above the preferred 170-character limit. Next: push the checked PR #364 head, then continue with the next incomplete locale, `cr`. |
| App: accessible labels for visible family photos | Round 93: visible matching tiles announce the user's saved caption and optional description; hidden tiles stay generic. No auto-identification or new fixed copy. Local Python and metadata checks pass. Flutter/Dart and screen-reader device checks remain open. |
| Website: answer-free Finish the Saying path | Round 94 moves the existing "Show the ending" action before the answer choices and makes it full width with a 64px minimum target. No copy or locale files added. Site tests, TypeScript, build and checker pass; built page inspected. Person, caregiver and screen-reader checks remain open. |
| Website: visible exit from browser games | Round 95 moves the existing localized "Done for now" link to the top of every game, before options and instructions. It keeps the same destination and event behavior; no text or locale files changed. Site tests, TypeScript, build and checker pass; Word Search inspected at desktop and phone width. Caregiver, participant and screen-reader checks remain open. |
| Website: keep coloring when changing pages | Round 96 retains each drawing's colored regions while the person switches between pages in the current game session; Clear this page affects only that drawing. No fixed copy, locale files, local storage or network behavior added. Site tests and build pass; page-switch recovery reproduced in the browser. Caregiver, participant and screen-reader checks remain open. |
| Website: make the coloring flower stem easier to tap | Round 97 adds a 36px non-scaling invisible hit stroke to the narrow stem while preserving the visible artwork; neighboring regions keep their original target sizes. Site tests (1,874), TypeScript, 16,878-page build and checker pass. A browser trial on the first version with several enlarged tap areas exposed a nearby leaf overlap; the final narrowed version was not browser-retested. No text or locale files changed. Participant, caregiver, phone and screen-reader checks remain open. |
| App: prevent changed strings from missing registered translations | Round 98 adds a CI gate requiring changed app ARB keys across all 185 language codes. It checks presence, not translation quality. No app text or locale files changed; source-language coverage stays 3/500. Python tests pass. |
| Website: keep game tones out of Read Aloud | Round 99 merged in PR #253 as `72bb7f47`; optional tap/match/done tones stay quiet during browser speech. No copy, storage, permissions, network requests or telemetry changed. Site checks pass; browser audio and user review remain open. |
| Website fixed-copy translation gate | Round 100 is implemented in `902703f6` and `2c45c2f1`; Website CI and all PR checks pass on head `661cca74`. CI checks changed `ui`, `games` and shared `play` dictionary strings across 190 active routes. It validates presence and message shape, not translation quality. No user-facing text changed; full-language count remains 3/500. |
| Website coloring completion feedback | Round 101 merged as PR #255 (`285b9c0`); the completion chime plays only when a coloring page changes from incomplete to complete. Later edits keep the ordinary tap tone. Website and required PR checks pass. No copy changed; full-language count remains 3/500. |
| Website Read Aloud queue state | Round 102 merged as PR #258 (`d7cd1cf`); queued speech keeps the Stop label and suppresses game tones. Website and required PR checks pass. No copy or locale files changed; full-language count remains 3/500. |
| Stop Read Aloud when the page is hidden | Round 103 merged as PR #260 (`0774f6ff`); queued or active speech stops when the browser marks the page hidden, and the Stop control resets without automatic resume. Website and required PR checks pass. No copy changed; full-language count remains 3/500. |
| Read Aloud visibility listener setup | Round 104 (`baf9f108`) installs the listener before its button can start speech, so a hidden-tab event is not lost during React effect setup. Site tests, TypeScript, build and checker pass locally; Flutter/Dart are unavailable. No copy changed; hosted checks and merge remain pending. |
| Read Aloud canceled-utterance state | Round 105 (`165cf08c`) ignores late `onend`/`onerror` events from canceled utterances after newer speech starts. No copy changed. Local site tests/build and an increased-heap site checker pass; the default `pnpm verify` checker OOM and hosted checks/merge remain open. |
| Partial app locale batch | PR #246 merged as `96da672` under a maintainer exception, adding three machine-translated, unreviewed app languages (117/185 total). This remains partial and does not count toward any full-185-language improvement. Free translation routes are still unavailable or out of quota in this run; no paid translation was used. |
| Website caregiving guide: home safety | New English guide offers a room-by-room review of common home hazards, with person-specific adaptations and advice on when to ask an occupational therapist or another qualified professional. Source and checks in Round 52; browser and caregiver/person review remain open. |
| Website guide: responding after a fall | New English guide explains immediate safety steps, local emergency escalation, follow-up after a fall and why families should not lift the person alone. Round 88; no person, caregiver, clinician or native-speaker review yet. |
| Website caregiving guide: travel planning | New English guide helps families decide whether a trip fits, keep familiar routines, prepare essentials and leave room to stop or change plans. Source and checks in Round 54; browser and caregiver/person review remain open. |
| Website caregiving guide: living alone | New English guide covers routines, agreed check-ins and practical support chosen with the person, without a fixed rule for when living alone must end. Source and checks in Round 55; browser and caregiver/person review remain open. |
| Website caregiving guide: mealtimes | New English guide covers calm table setup, familiar food, simple choices, enough time and room for independence, with professional advice for new swallowing or appetite concerns. Source and checks in Round 56; browser and caregiver/person review remain open. |
| Website caregiving guide: bathing | New English guide puts privacy, permission, routine and stopping first when helping someone bathe. It offers simple alternatives and directs physical safety changes to qualified professionals. Source and checks in Round 57; caregiver/person review remains open. |
| Website caregiving guide: pet care | New English guide helps a person with dementia keep pet-care tasks that matter to them, with specific check-in and backup support for the person and animal. Source and checks in Round 58; no clinician, caregiver or animal-care professional review yet. |
| Website caregiving guide: oral care | New English guide helps caregivers keep mouth care familiar and consensual, coordinate with other helpers, and seek dentist advice for pain, dentures or new difficulty. Source and checks in Round 60; no person, caregiver or dental-professional review yet. |
| Website caregiving guide: dressing | New English guide supports familiar clothing, small choices, privacy and one step at a time, with a doctor check for new difficulty. Source and checks in Round 61; no person, caregiver or clinician review yet. |
| Website caregiving guide: toileting and continence | New English guide covers privacy, familiar cues, calm accident response, fluid safety and professional help for new problems. Source and checks in Round 62; no person, caregiver or continence-specialist review yet. |
| Website caregiving guide: driving | New English guide helps families discuss driving concerns early, seek qualified evaluation and plan transport alternatives while respecting the person's role and choice. Source and checks in Round 63; no person, caregiver or driving-specialist review yet. |
| Website caregiving guide: doctor visits | New English guide helps prepare questions and observations, include the person with consent, protect private discussion and leave with clear follow-up steps. Source and checks in Round 64; no person, caregiver or clinician review yet. |
| Website caregiving guide: hospital visits | New English guide helps prepare for planned and emergency hospital visits, share relevant care preferences with staff and check the discharge plan. Source and checks in Round 65; no person, caregiver or hospital-staff review yet. |
| Website caregiving guide: pain | New English guide helps caregivers ask about pain, notice changes without treating them as proof, and share observations with a health professional. Source and checks in Round 66; no person, caregiver or clinician review yet. |
| Website caregiving guide: drinking | New English guide supports familiar drink choices and gentle offers through the day, warns against fluid restriction and refers new swallowing or hydration concerns to professionals. Source and checks in Round 67; no person, caregiver or dietitian review yet. |
| Website caregiving guide: in-home care | New English guide helps families define tasks, compare provider experience, ask about backups and check the fit with the person's preferences. Source and checks in Round 68; no person, caregiver or provider review yet. |
| Website caregiving guide: residential care | New English guide helps families compare care communities, ask about daily life and staff, and plan a move with the person. Source and checks in Round 69; no person, caregiver or care-home staff review yet. |
| Website caregiving guide: medications | New English guide covers shared medication lists, routines the person accepts, pharmacist questions and avoiding unapproved changes. Source and checks in Round 70; no person, caregiver, pharmacist or prescriber review yet. |
| English guide-hub search | Local search on the long Activities and Caregiving hubs filters titles, descriptions, summaries and key points without a network request or search history. Headless browser interaction checked in Round 71; assistive-technology and caregiver review remain open. |
| Website caregiving guide: adult day programs | New English guide helps a person and family compare activities, staff, services, transport and fees, with a visit based on the person's comfort. Source and checks in Round 72; no person, caregiver or adult-day staff review yet. |
| Website emergency plan with dementia | New English guide turns Alzheimer's Association and FEMA advice into a short plan for backup helpers, communication, supplies and transport. Round 73; follow local emergency instructions; no caregiver or person review yet. |
| Website guide for talking with children about dementia | New English guide supports honest, age-aware conversations and preserves the child's routines, privacy and boundaries. Round 74; care stays with adults; no child, parent or caregiver review yet. |
| Person-first language in the art-project guide | Replaced "dementia patients" in the English page title, search title, summary and FAQ with respectful person-first wording. Round 75; native-speaker and caregiver review remain open. |
| Website guide: first steps after dementia diagnosis | New English guide helps someone diagnosed and their family choose follow-up, support and future-planning conversations at a self-directed pace. Round 76; no person recently diagnosed, caregiver or professional review yet. |
| Future-care conversation prompts | The after-diagnosis guide now gives optional, one-question-at-a-time prompts and consent-based note-taking, while keeping medical and legal choices with the person and qualified local professionals. Round 87; no recently diagnosed person, caregiver or clinician review yet. |
| Website guide: work after younger-onset dementia | New English guide helps people consider continuing, changing or leaving work and raises local privacy, safety and benefits questions without giving legal advice. Round 77; no worker, caregiver or professional review yet. |
| Website guide: when someone does not recognize you | New English guide helps families respond to non-recognition without quizzing, arguing or making assumptions, and points sudden changes to urgent care. Round 78; no personal or clinician review yet. |
| Missing-person response guidance | Updated the canonical English home and outdoor activity guides to remove a fixed 15-minute wait and search radius, and direct caregivers to contact local responders promptly. Round 79; 189 translated copies per guide still need this correction; local procedures vary; no caregiver or law-enforcement review yet. |
| Website guide: family disagreements about dementia care | New English guide helps families discuss one care question at a time, share tasks by ability and preference, and seek outside help when needed. Round 80; no family or caregiver review yet. |
| Website guide: suspicion and accusations with dementia | New English guide helps caregivers check concerns without arguing or dismissing possible theft or abuse, and seeks professional help for new or distressing changes. Round 81; no caregiver or professional review yet. |
| Website guide: money support and scam response | New English guide distinguishes bill review, trusted contacts and transaction authority; gives scam checks and U.S. reporting steps while keeping the person involved. Round 83; no person, caregiver, financial/legal professional or native-speaker review yet. |
| Website guide: hallucinations and dementia | New English guide offers calm, honest responses, sensory/environment checks and immediate help guidance for sudden confusion or multi-sensory hallucinations without diagnosing the cause or advising medicine changes. Round 84; no person, caregiver, clinician or native-speaker review yet. |
| Website guide: anger and aggression | New English guide puts immediate safety first, explains when to step back and pause a task, and gives medical/emergency escalation guidance without diagnosing the cause or recommending restraint. Round 85; no person, caregiver, clinician or native-speaker review yet. |
| Website guide: long-distance caregiving | New English guide helps a person choose who is involved, divides remote tasks, sets an agreed update and backup plan, and supports local caregivers while respecting privacy. Round 86; no person, caregiver, clinician or native-speaker review yet. |
| Traditional Chinese warning-signs wording | Rephrased the diabetes-related low-blood-sugar phrase to describe people with diabetes, rather than label them as patients. The patient-wording warning is gone; native-speaker review remains open. See Round 59. |
| 35 sourced guides at launch (16 activities, 7 caregiving, 10 brain health incl. prevention and fasting); 38 on 2026-10-31 (21 activities, 7 caregiving, 10 brain health) | Written with cited, opened sources; brain-health pages carry a health notice; not reviewed by a clinician (the editorial policy says so) |
| SEO/GEO: titles, descriptions, canonicals, JSON-LD, sitemap, robots, `llms.txt`, `llms-full.txt`, share images | Implemented; `scripts/check-site.mjs` passes with 0 errors |
| Privacy: no ads or accounts; Google Analytics 4 since 2026-10-25 (signals and ad personalization off), not loaded on photo pairs, which is local only. Since 2026-11-15, GA4 loads in the EEA, UK and Switzerland only after the visitor chooses Allow (country from the same-origin `/cdn-cgi/trace`; unknown country asks); the privacy notice has a button to change the choice | Implemented; photo pairs made no network requests after photos were chosen, and the `_headers` CSP (`connect-src 'self'`) blocked a test request to another site |
| Accessibility | axe-core (WCAG 2.2 AA + best practice): no violations on the 11 pages scanned. Independent code review fixes applied (picker focus ring, focus after answers, one completion live region, word-search arrow keys and 48px cells, 48px footer links). No assistive-technology user testing |
| Exceptions recorded | Calm breathing is the one paced activity (stops on a tap or after six breaths), recorded in `DESIGN.md` |
| App legal pages (moved from `streamentry/golden-moments-web`, 2026-10-25) | `/app-privacy/`, `/privacy-choices/`, `/safety/`, `/support/`, `/help/` and `/legal/` added; app license merged into `/terms/`; copy updated for iOS 1.4.0 (family photos live, Firebase removed, Cloudflare hosting, current button labels). `check-site.mjs` guards each page; `pnpm check:live` checks them after deploy. Not deployed yet, not legally reviewed. The old site's demo, home and activities pages were dropped: the games and guides here replace them. Checklist moved to `docs/legal/app-review-gates.md` |
| Deployment | Live at <https://dementiaactivities.games> (RunLumi account, 2026-10-25); www 301-redirects to the apex; no external requests or CSP violations on the live home and picture-pairs pages. `web@dementiaactivities.games` forwards through Cloudflare Email Routing (test delivered). Dashboard items left: Always Use HTTPS, turn off Web Analytics auto-setup, Search Console and Bing |

Open items for the maintainer: legal review of the website privacy notice and terms; the Play listing link points at the existing package while 1.4.0 awaits review. The app (`lib/shared/utils/support_info.dart`, `lib/features/legal/`), `metadata/*.json` and both store consoles still link to `streamentry.github.io/golden-moments-web/`: after deploying the moved pages, switch them to `dementiaactivities.games` in the next app release, then retire or redirect the old site. The app shows `apple@locuno.com` while the site pages use `web@dementiaactivities.games`.

## Golden Hour design pass and website auto-deploy (2026-10-30)

| Deliverable | Status |
| --- | --- |
| `DESIGN.md` rewritten: Atmosphere and Signature details, a gold ramp (`primary-deep`, `accent-pale`, `accent-deep`), `surface-raised`, `secondary-container`/`-outline`, `on-ink*`, `shadow-ink`, Fraunces display typography, `rounded.sm`, `spacing.mat`, mirrored component list for the website | Lint 0 errors / 0 warnings; every color token has a Dart constant and the drift test checks both directions |
| Fraunces Bold (OFL) bundled for headlines in the app (`assets/fonts/Fraunces-Bold.ttf`, 36 KB) and the website (`fraunces-latin-700-normal.woff2`, 18 KB): one static instance of the variable font, recorded in `asset-provenance.json` | `gmBuildTheme` display/headline/title-lg roles use it; strict analysis and the full suite pass locally; seen on the iPhone simulator (home, picture packs). No real-device or 200% device evidence yet |
| Mounted print in the app (`GmMountedPicture`): print-white mat with a hairline, corners 16 → 8 → 4 | Tests updated; seen on the simulator pack cards |
| Website: tokens, Fraunces headings, sunrise rule on the header, Honey rule on the footer, umber shadows, tokenized notices, game badges and the breathing circle | `pnpm verify` passes (20 tests, 72 pages, 0 check errors); home and a guide inspected at desktop and 375px, no overflow |
| Fix: `_revealFinish` threw on a heading taller than the viewport (large text in a short window) | Fixed in `gentle_game_page.dart`; covered by the existing ux_detail tests, which now load both shipped fonts |
| Website deploys itself: `site.yaml` `deploy` job on pushes to `main` publishes the checked build with `wrangler deploy`, then runs IndexNow | Needs `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID` repository secrets before the first merge; until they exist the job fails and `pnpm run deploy` by hand still works |

Next: add the two secrets, merge, watch the first deploy; re-check the app at 200% text on iPhone SE and iPad with the serif headlines; refresh the OG images (`scripts/og-games.mjs`) and store screenshots so they carry the new headline type.

## Growth pass: ratings, reminders and ASO (2026-10-30, 1.5.0+9 candidate)

Owner goal: from about 10 to 100 installs a day, with high retention. Maintainer decisions on 2026-10-30: add Apple's rating prompt plus a Help link (reverses the 2026-10-18 "no rating request" choice; GM-034) and build opt-in reminders (GM-038, R3, now approved). Both use a small iOS channel in `AppDelegate.swift` with no new package; Android hides reminders and gets only the Rate link to Play. iPhone shares now carry the App Store link. Keywords, promotional text and the Play short description were rewritten (see `docs/strategy/us-aso.md` › October 30, including console actions such as the 16+ age rating).

Evidence: strict analysis clean, 450+ Flutter tests pass with 79.8% line coverage, 64 Python tests and metadata checks pass, DESIGN.md lint 0/0. iOS 26.5 simulator, debug build: Apple's rating sheet appeared on Home after a finished game with seeded counters, never on the finish message (`docs/release/evidence/1.5.0/`); the notification question appeared only after "Turn on reminder", and scheduling succeeded. Not device-verified, no VoiceOver run, Android not built.

## App localization infrastructure (2026-10-31, GM-036 partial)

Maintainer request: make the app ready for 20 languages; translations are a later step. All user-visible strings in `lib/` (320 keys) now live in `lib/l10n/arb/app_en.arb`, each with a translator description; share text, reminder notifications and problem-report labels take the app language (report codes stay English). `supportedLocales`, a locale resolver (Traditional Chinese by script or TW/HK/MO region, any Portuguese to `pt_BR`, unknown languages fall through to English) and iOS `CFBundleLocalizations` list the 20 languages; every non-English ARB holds only `@@locale`, so missing text falls back to English. Layout uses directional padding/alignment for Arabic; the photo puzzle grid stays left to right on purpose.

Evidence: strict analysis clean, full Flutter suite and new ARB, locale and Arabic/long-German layout tests pass locally (counts in the PR); Python and metadata checks pass. Not done: translations and device/screen-reader checks. (The release gate written here, English text until reviewed translations exist, was replaced the same day by the maintainer decision below.)

Language plumbing (same day): picture-pack names, descriptions, themes and spoken captions read from `assets/data/i18n/packs_<locale>.json` overlays through `PackTextDelegate`, field by field over the English catalog and following language changes; `packs_en.json` is generated by `scripts/pack_text.py` as the translator source and checked against the index. iOS bundles `InfoPlist.strings` (photo permission text, display name) for all 20 languages through an Xcode variant group with matching `knownRegions`; Android 13+ gets `locales_config.xml` for the per-app language setting. Translator files and checks: [localization](docs/engineering/localization.md).

Translations (same day): by maintainer decision ("ship now, review later") all 19 languages have machine-made, unreviewed app text (320 messages each, plurals per language), picture-pack text and photo permission text. Evidence: `check_arb.py` and `pack_text.py --check` pass for every language; strict analysis clean; 528 Flutter tests and the Python tests pass, including Arabic right-to-left layout with the real Arabic text. Not done: native review of any language, screenshots per language, device and VoiceOver/TalkBack runs, and localized store listings. Release 1.6.0 (20 languages) is prepared but not built, uploaded or submitted: see [the release record](docs/release/app-store-1.6.0-build10.md) for the signing and approval blockers. Native review: [guide, order and sign-off steps](docs/engineering/native-review.md); per-language status lives in `localization.languages` in `docs/specs/release-status.json` (all unreviewed, checked by `tests/test_localization_status.py`). Reviewer flags so far: the Italian chrysanthemum caption (a funeral flower in Italy), the Thai rating label uses the Thai word for score, Settings/Notifications names in iOS per language need a device check.

## Plan and activity measurement (2026-10-31, proposal)

[docs/plan/README.md](docs/plan/README.md) reconciles `docs/strategy/category-leader.md` with the earlier ten-language plan in nine short sections: own one job ("find something comfortable to enjoy together in the next minute") for US families at home, with activity staff as a tested second segment; keep the care-platform bet as a named alternative with the evidence that would switch to it; read all five "#1" measures as one scorecard first; then the 7/30/90/365-day gates and twelve maintainer decisions. Detail moved verbatim to [docs/plan/detail.md](docs/plan/detail.md); facts checked and corrections are in [docs/plan/verification.md](docs/plan/verification.md). Nothing in it is approved, scheduled or verified on a device.

| Deliverable | Status |
| --- | --- |
| Website activity events through the existing GA4 tag (`site/src/lib/track.ts`, `GameFrame`): `activity_start`, `activity_restart`, `activity_done`, `activity_print`, and an optional "Did this help today?" (`activity_feedback`, answer `yes` or `not_really`) | Implemented; unit tests, build and site checks pass; the start-once and print-only-on-printable-sheets rules have unit tests; the rest (start on a click only, the question appearing after the first click, focus moving to the reply, 56px buttons, nothing loaded or sent on Photo pairs) was checked by hand in the built-in browser under the Workers runtime with a stubbed tag, and has no automated component test. Privacy notice updated. **New website telemetry: merging is the maintainer's decision** |
| First scorecard reading (2026-10-31, `scripts/store_scorecard.py`, iTunes Search API, US, top 50: approximates App Store search, not identical to it) | iOS 1.5.0 live, 0 ratings from 0 ratings. Rank: #1 "dementia activities", #2 "reminiscence dementia", #4 "alzheimers activities", #17 "dementia games", not in the top 50 for "alzheimers games". The API reports an advisory rating of 17+ (our docs say 16+; unverified whether these are the same band) and genre Games (the docs say Puzzle). Not read yet: first-time downloads and deletions (Apple has produced no daily data), indexed pages (Search Console and Bing unverified), helpful rate, reuse, comprehension, Google Play rank and rating count (no public API; read by hand) |

Next, in order: merge the activity events; verify Google Search Console and Bing Webmaster Tools and submit the sitemap; register `answer` as an event-scoped custom dimension in GA4; record the first scorecard (plan section 3); send the reuse pilot messages; re-answer the App Store age questionnaire truthfully (not just to lower the rating); create the App Store campaign provider token for `ct=web`.

## Update 2026-11-01 (proposal, not status)

[docs/plan/README.md](docs/plan/README.md) now records: 1.6.0 (20 languages) submitted on both stores and **awaiting review, not approved**; the website live in 20 languages with 19 translations noindex until native review; all translations machine-made and unreviewed by maintainer decision, which overrode the plan's "measure first" order. New gate: 30 days after approval, compare first-time downloads by territory (assumption: 20% outside the US or in Spanish or Vietnamese). Highest-leverage next action is still the 20-household reuse pilot. Unreconciled: the iTunes API reports age 17+ and genre Games, our docs say 16+ and Puzzle; the tier in App Store Connect has not been read. Claims re-checked at primary sources are in [verification](docs/plan/verification.md) §5 and §6. Nothing here is approved.

## Apple App Store full localization list (2026-11-06, PR #145; unreviewed)

Apple lists 50 App Store localizations (developer.apple.com, App Store localizations reference, read 2026-11-06). Before this change the app had 33 non-English ones. Added: Catalan, Czech, Danish, Greek, Finnish, Hebrew, Croatian, Hungarian, Norwegian Bokmål (app `nb`, App Store `no`), Portuguese (Portugal), Slovak, Slovenian and Swedish. Each has the app ARB (375 keys), picture-pack overlay, iOS `InfoPlist.strings`, store listing text, and website UI, games and play dictionaries, all machine-made and marked unreviewed. Portuguese resolution now gives Portugal `pt_PT`; everything else stays `pt_BR`. Website: the site build passes (3,378 pages, 651 site tests, `check-site` 0 errors, 489 title-length warnings). Flutter: `gen-l10n`, strict analysis, the full test suite (597 tests) and 101 Python tests pass.

Not verified here: the CI result on the final head, any device or simulator run in the new languages, and App Store state. Not done: the 40 guides per new language (the site falls back to English for each missing guide), the three English regional variants, native review of any of the 13 languages, a device or VoiceOver run in them, and App Store Connect localizations. Those need the current version 1.7.0 approved first (it is awaiting review), or a later version. Nothing was uploaded, built for release or submitted.

## Top-50 languages (2026-11-02, all 31 new languages and all their guides written and merged; unreviewed)

Maintainer goal: the web and the app in the top 50 languages. The 20 already built (19 languages; Chinese counts once) are all in the top 50, which leaves **31 new ones**: Bengali, Urdu, Marathi, Telugu, Swahili, Hausa, Punjabi, Filipino, Tamil, Persian, Amharic, Javanese, Gujarati, Kannada, Yoruba, Pashto, Malay, Oromo, Burmese, Malayalam, Sindhi, Odia, Uzbek, Igbo, Sundanese, Zulu, Azerbaijani, Somali, Assamese, Romanian and Nepali. The list is the 50 most spoken *written* languages by total speakers, with spoken varieties merged into their written standard. Sources: Ethnologue's published ranks 1 to 20, Wikipedia's copy of the Ethnologue list for 21 to 38, and per-language infoboxes for the tail, so languages 32 to 50 are provisional (details and what could not be verified are in the research notes of this change). 1.7.0 (build 11, 50 languages) was built and submitted on both stores on 2026-11-02 at the maintainer's direction and is awaiting review ([release record](docs/release/app-store-1.7.0-build11.md)); 1.6.0 read `READY_FOR_SALE` in App Store Connect.

| Deliverable | Status |
| --- | --- |
| Waves 1 to 6 (31 languages in all, merged in stacked PRs 116 to 121 and the wave 6 PR): Bengali, Persian, Hausa; Urdu, Marathi, Telugu, Tamil, Gujarati; Punjabi, Filipino, Romanian, Malay, Swahili; Kannada, Malayalam, Nepali, Azerbaijani, Amharic; Burmese, Uzbek, Odia, Assamese, Pashto; Yoruba, Igbo, Zulu, Somali, Oromo; Javanese, Sundanese, Sindhi | Every language has the app ARB (375 keys), pack overlay, iOS strings, store draft and three site dictionaries, all machine translated and recorded unreviewed. Translator confidence is medium for the larger languages and low to medium for the low-resource ones (Hausa, Amharic, Burmese, Pashto, Sindhi, Somali, Oromo are the weakest). Full Flutter suite and site checks passed for each wave (waves 1 to 5: 567 to 587 tests; astro build 1,663 pages in wave 4; `check-site` 0 errors) |
| Pilot: Bengali, Persian, Hausa (app ARB 375 keys, pack overlay, iOS strings, store drafts, three site dictionaries each) | Written as machine translation, unreviewed. Per-file translator confidence: medium for Bengali and Persian, low to medium for Hausa. All checks pass: `check_arb`, `check-translation`, `store_locales`, `pack_text`, 101 Python tests, 79 Flutter l10n tests, 275 site tests, strict analysis, `astro build` (1,215 pages), `check-site` 0 errors |
| App seen in the iOS 26.5 simulator in Persian (right to left, mirrored), Bengali (conjunct consonants) and Hausa (hooked letters, Material widgets) | Home, a game screen and the Material app bar render correctly; debug build; no device, no VoiceOver, no 200% text run, no Android |
| `scripts/register_language.py` | One idempotent step registers a language in every registry (pack_text, Info.plist, Xcode, Android locales, store locales, site locales, font stacks, review status, checkers); table holds all 31 languages; tested on a copy of the real files |
| Flutter has no Material or Cupertino text for Hausa, Yoruba, Igbo, Javanese, Sundanese, Oromo, Somali, Sindhi | Fallback delegates serve English widget text for those only; tested for all eight |
| Low-resource languages cannot supply 30 genuine sayings | `NO_SAYINGS_GAME` leaves Finish the saying out for 19 languages (examples: Hausa 18 sayings the translator was sure of, Uzbek 20, Burmese 0, Oromo 0) instead of padding with invented ones; Burmese and Yoruba also have no word search grid |
| Weakest translations (Hausa, Amharic, Burmese, Pashto, Sindhi, Somali, Oromo) | Indexed like every other language (maintainer decision, 2026-11-01): they were held for a day, then released. `HELD_FROM_INDEX` stays in `locales.ts`, empty, as the way to pull one back out; pages say they are unreviewed. Review these first |
| Long-form guides | All 40 guides are translated into all 31 new languages (PRs #124 to #142), machine made and unreviewed; US-only 911 and helpline numbers became local-number wording and the trivia guides use local questions; Burmese trivia has 36 questions, Uzbek 42 |

Not done: native review of any language; picture captions the translators could not name (left in English); store listing names are kept mostly in Latin letters or short local phrases, which gives limited local search value; most of these languages have no App Store or Google Play listing locale at all (Zulu has Google Play `zu`, Odia has App Store `or-IN`, Burmese Google Play `my-MM`); 1.7.0 is submitted on both stores and awaiting review, not approved. A site deploy to main publishes the pages for every language; the weakest are indexed too (decided 2026-11-01), so review them first

## Mobile visual audit follow-up (2026-11-11; separate maintenance review)

Rendered every mobile screen at phone, small phone, iPad and 200% text and fixed what was wrong: the experimental puzzle's pieces now show their own part of the picture; Plan my day uses equal-width chips instead of a word-breaking segmented control; Daily moment scrolls at large text; five app-bar titles wrap; the game tool buttons line up. Maintainer decisions the same day: picture packs keep hidden tiles (a gentle-board version was reverted); Look together shows no count for the included drawings; the four-tile starter puts each pair on a diagonal; text follows the phone's size from 100% to 200% (larger sizes broke words on phones). Evidence: `docs/improvements/TRACKING.md` › Mobile visual audit follow-up. No device or person checks.

## Next in order

0. Run the device and human scenarios in [docs/release/device-acceptance.md](docs/release/device-acceptance.md) and record evidence per its format.

1. Record full strict CI for the bundled catalog without hiding spelling or coverage failures. The formatter cleanup is retained and the temporary helper is removed.
2. Complete device, offline, failure, rotation and accessibility checks in `docs/release/1.3.0.md`.
3. Test screenshot comprehension with five target caregivers, then capture the actual passing build.
4. Measure US App Store activity/game queries using the worksheet; unknown demand remains unknown.
5. Review privacy, advertising declarations, age rating, language availability and disease positioning before manual submission.

Design follow-ups: set `appStoreUrl` in `lib/shared/utils/share_util.dart` once the App Store listing exists (Apple devices are told to search by name until then). The app is light-only by decision; do not add a dark theme.

## Senior-first specification and next product slice

Read the [specification map](docs/specs/senior-first/README.md), [feature catalog](docs/specs/senior-first/feature-catalog.json), [roadmap](docs/specs/senior-first/roadmap.md), and [comparative validation plan](docs/specs/senior-first/validation.md).

The proposal contains 40 identified capabilities/quality requirements, with baseline state, phase, dependencies and acceptance tests. It is not a directive to build all 40 at once. R0 hardens the existing promise; R1 makes return/personalization easier; R2 validates individual new modes; R3 remains conditional.

Within R0 usability work, the first slice, **board first, visible exit, optional settings** (GM-001/002/005/012/013/016, plus GM-003 preferences), is implemented for the gentle matching screen, and the October 18 R0/R1 continuation (below) extends it to the home screen, Look together and the legacy picture-pack route. Still open: device, screen-reader and human evidence for all of it, and the catalog items listed in that section. Preserve the PR #48 design tokens, contrast fixes and calm legacy UI. Address the timed legacy mismatch/hint and platform-link follow-ups within the same release-hardening phase; do not revive clocks, scores or confetti. Observe independent and shared users before choosing new activities.

Execution status remains here and in release evidence. The feature catalog is a design map, not a parallel claim that requirements have passed. Agent-guidance PR #46 was separate at the baseline read; do not overwrite its work or infer it is merged.

### Senior-first execution tally

All 40 catalog IDs have an entry in `release-status.json` › `senior_first_features` (enforced by `tests/test_senior_status.py`). Current tally (PRs #61-#66 merged to main on 2026-10-19): 4 deferred, 13 implemented unverified, 6 not started, 17 partial. Nothing is `verified`: no native device, VoiceOver/TalkBack, upgrade, traffic-capture or human-pilot evidence exists, and every release gate in that file is still pending. R2 items wait on pilot evidence; R3 items are deferred and not authorized.

## Maintainer decisions (2026-10-18)

Recorded at the maintainer's instruction; each is scoped and reversible.

- **Coverage gate loosened.** `min_coverage` is 62 in `.github/workflows/main.yaml` (template default 100, which this codebase could never meet; first set to 45, then ratcheted after the dead downloader was removed and 64.93% was measured). It is a floor just under the measured level, to be raised as coverage grows and never lowered silently.
- **Spell-check scope.** The legacy translated store descriptions in `docs/store-description/` are excluded because an English dictionary cannot check them (and their non-English medical claims are not reused); about 28 genuine technical words were added to the dictionary.
- **Legacy downloader removed** (35 unreachable files and seven unused packages). Stored files from older installs are not touched. Native iOS/Android builds still need to confirm the plugin removal.
- **Firebase removed.** The maintainer first kept Firebase for possible engagement measurement, then decided to remove it. `firebase_core`, `firebase_analytics` and `firebase_crashlytics`, the Android Google-services plugin and `google-services.json`, iOS `GoogleService-Info.plist` and its Xcode references, and the collection flags are gone; `tests/test_network_boundary.py` keeps them gone. Engagement is measured by consented diaries and interviews per `docs/specs/senior-first/validation.md`. On 2026-10-18 the iOS lock files were regenerated on a Mac (no pods besides Flutter; both `Package.resolved` files removed, Firebase was the only remote Swift package) and an unsigned release build was inspected: no Firebase or Google measurement code is linked (details in `docs/release/network-privacy-audit.md`; the lock files are now guard-tested). A signed archive, the merged Android manifest and an app-level privacy manifest decision remain open. Updated 2026-12-19: Firebase stays removed, but the claim that no analytics exists is superseded by the first-party anonymous usage statistics decision below.
- **PR #54 merged** at the maintainer's instruction after its own checks passed.
- **Support contact:** the Help page shows, as copyable text (never opened by the app), the `support_url` and `terms_url` from the store metadata, the mobile-app privacy policy (`/app-privacy/` on the same site) and the support address the maintainer publishes (`apple@locuno.com`). Open findings for the maintainer: (1) the metadata `privacy_policy_url` points at the general website notice (`/privacy/`), not the app policy; (2) the site's privacy-choices page says to choose "Remove" while the app says "Remove this copy"; (3) the iOS share link stays unset because the published App Store listing is named "Memento Maze" and I cannot confirm it is this app and bundle.
- **Not decided by the assistant:** the image rights review needs the maintainer or a qualified reviewer; nothing was marked reviewed.

## Deferred

Photo-deck exchange, family/iCloud sync, multiple albums, recordings and payments. Optional local reminders also require a separately approved permission/product decision. Documented future acceptance criteria do not authorize implementation. No infrastructure expansion before observed repeat use. No diagnosis, cognitive scoring or treatment functionality.

Stop publication for destructive imports, offline-start failures, unexpected sensitive-data transmission, misleading medical expectations, unresolved content rights, or screenshots of unimplemented behavior. Weak keyword demand is a distribution signal, not a reason to add unrelated diseases.

## October 18 senior-first R0/R1 continuation

Pinned Flutter 3.47.7 / Dart 3.13.5 installed locally; Xcode 27.1 with the iOS 26.5 simulator available; **no physical device and no Android SDK** (installing the Android SDK needs its license accepted by the maintainer). Work split into reviewable PRs, each with an independent review where it touched data or accessibility; the maintainer approved merging them in order on 2026-10-19, and each was merged only after its branch was updated with main and all seven CI checks passed on that exact commit. Nothing is device-verified.

| PR | Scope (feature IDs) | Evidence |
| --- | --- | --- |
| #61 | Test reliability: preference leakage between files under `very_good --optimization`, condition waits in the photo journey | Journey flake reproduced in CI on #63 and under local load |
| #62 | Look together complete (GM-008, GM-002), one Start in the first view at large text (GM-001), rotation (GM-016), backup note on delete (GM-027) | 209+ tests; iOS simulator walkthrough of home, Look together, hide, game |
| #63 | iOS lock files regenerated after the Firebase removal (GM-028) | Unsigned release build: no Firebase/measurement code, identity unchanged; guard covers lock files |
| #64 | Legacy picture-pack route: quiet default, Reduce Motion, tile semantics, fixed exit, reflow (GM-002/003/012-016) | 228 tests; web release build passes all browser smoke checks |
| #65 | Favorites and Not for me for included packs, Suggested packs, empty-topic explanation (GM-020/024/026) | 270 tests; 11 browser smoke checks incl. hide, reload, show again |
| #66 | Photo storage hardening: staged writes, no link following, no loss on stat errors, adoption, upgrade fixtures (GM-018/027/030) | 244 tests; two data-loss reviews, final verdict approve |

Simulator journeys on the integrated build (iOS 26.5, iPhone 17 Pro Max, debug, fresh install): launch → one-tap start → choose a tile → Done for now → reopen → Carry on restored the board; Your family photos → system picker (no permission prompt) → three photos copied as metadata-free 1024-pixel PNGs → caption and favorite saved → Look together showed the caption on request → game used the photos without cropping → Remove copy deleted one copy and its details only. Two defects found this way were fixed in #62 (clamped helper text, a destructive button labelled 'Continue'). Simulator runs are not device, VoiceOver or user evidence.

End-to-end and UX pass (stacked on #67): an `integration_test/` suite drives the real app through seven journeys (first game, stop and resume, comfort settings, Look together, an installed family collection without the picker, the picture-pack library, and 200% text). All 8 tests pass on the iPhone 17 Pro Max and iPad Pro 13-inch simulators (iOS 26.5); run with `flutter test integration_test -d <simulator>` (see `integration_test/README.md`; it clears app data). A screen-by-screen review at phone, 200% text and iPad sizes led to: a picture of the activity on Home, a calm 'All pairs together.' finish, unclamped app-bar titles, measured button pairs, a clearer library ('Picture packs', tile counts instead of difficulty words, one column on phones, 1px Driftwood card borders), honest card backs for hidden tiles, and Look together keeping the picture in sight. Running the suite at 200% text on the iPhone found three real defects, all fixed with regression tests. Simulators are not physical devices or screen-reader runs.

Detail pass (after #70): a review of 24 screen states at phone, 200% text and iPad sizes, including family-photo grids, photo options, dialogs, the picture puzzle and the pack page. It led to:
- Confirmations that make the safe choice the filled primary, with full-width stacked actions when labels do not fit.
- Play again as the primary action on the pack-game finish.
- A 1px line above fixed bottom bars only while content continues beneath them, and a linen app bar when content scrolls under it.
- At 200% text, a finished board scrolls its closing words into view (a jump with Reduce Motion).
- Equal-width comfort chips in full rows.
- Picture-puzzle exit labels that no longer break mid-phrase, and a puzzle board that grows on iPad.
- Full-width sheet actions.
- A Classic Cars cover and captions that show and name the pack's own cars.

New journeys J8 (help and privacy offline, a note sent nowhere) and J9a/J9b (confirmations at 100% and 200%) bring the suite to 11 tests, all passing on the iPhone 17 Pro Max and iPad Pro 13-inch simulators (iOS 26.5). The family-photos journey also caught Home throwing a negative-height layout error under a keyboard, now fixed with a regression test. Widget tests: 377 pass, also in one isolate in random order, with 78.7% line coverage. The browser smoke passes 11 of 11. Simulators are not physical devices or screen-reader runs.

Maintainer decisions, made on 2026-10-19 at the owner's request ("make the right decision"):
- **Sound default:** keep library music and sounds off for installs that never chose; stored choices are kept. The release notes now say so.
- **App-level privacy manifest:** added `ios/Runner/PrivacyInfo.xcprivacy`. It declares no tracking, no collected data, and the app's own reasons for file timestamps in its container (C617.1) and its preferences (CA92.1), and it is built into the app. Flutter.framework and the plugin bundles keep their own manifests. The signed-archive privacy report remains a release gate. Updated 2026-12-19: it now also declares the two data types of the anonymous usage statistics (Product Interaction and Device ID, not linked, not tracking); see `docs/specs/telemetry.md`.
- **Corrupt photo list:** a "keep what can be verified" recovery, only on request. The damaged list is set aside, never deleted, and the copies whose content matches their names come back with their details. A list from a newer app version is never moved.
- **Car pack content:** named for what it shows, as *Cars and Trucks* under the *Cars* topic. Its cover, preview and topic icon are the pack's own photos. Genuinely vintage car photos would be new content for the GM-025 rights review. The 12 store screenshots were then recaptured from main at `fce00d7` and placed in the approved frames (GM-033); see `assets/screenshots/en-US/README.md`.


Picture-pack library as an album (after #76): with the owner's approval, the 8 covers and 5 topic pictures were fetched again from their recorded Unsplash sources at 1200x675 and 480x480 (about 1.2 MB more in the app). Pack and topic cards now mount the picture like a print (inset, rounded, decoded at the size shown), lead with a larger title, and keep favorite and "Not for me" in a footer under a hairline. The 121-asset mapping is unchanged.

Next executable actions, in order: run `docs/release/device-acceptance.md` on a physical iPhone and iPad (VoiceOver walkthrough of start/play/stop/import/remove, rotation, Reduce Motion, airplane-mode fresh install, upgrade from the App Store build); install the Android SDK only with the maintainer's license acceptance and repeat; then the five-caregiver comprehension test and genuine screenshots (GM-033). R2 stays at the unshipped GM-009 prototype until the pilot (GM-039) chooses; R3 stays deferred.

## October 18 store publication continuation

Pulled latest main `de84c46`. Corrected ASO offline copy for all eight bundled packs, added a Google Play US-English draft and export validation, and aligned website/help/privacy/terms URLs with the [GitHub Pages website](https://streamentry.github.io/golden-moments-web/). The selected name remains `Dementia Games: Golden Moments` and subtitle `Alzheimer's Photo Activities`.

Strict analysis and all 109 Flutter tests passed on the latest native source; metadata/Python checks pass. Google Play confirms replacement-key activation on October 20, 2026 at 13:38 UTC (20:38 Vietnam time); uploads are blocked until then. The latest runtime source archived successfully. Removed the unused Flutter launch-image placeholders and aligned the launch background with DESIGN.md; the final signed archive and IPA export passed, with the placeholder warning resolved. The prior 2aecea2 IPA is not the current candidate. Remaining native/device/privacy/caregiver/screenshot gates are not marked passed by these checks. Store changes must remain drafts until those gaps and matching screenshots are resolved.

Release evidence for this continuation: all 109 Flutter tests and strict analysis passed; 25 Python tests and both metadata export checks passed. Hosted web visual, design, gentle-activity and metadata checks passed. The unchanged full-coverage gate reports 36.83% against 100%; the English spelling job still flags translated/historical store text. Those failures remain visible. Website PR #3 deployed commit `48ded15ae94080d13c93b797a8c71f2f8fb85f09`; home, help, terms and privacy all returned HTTP 200 with expected updated content.

App Store Connect version 1.3.0 was created and US-English name/subtitle plus description, notes, keywords, support and marketing URLs were saved. The browser session disconnected before privacy-link and Play listing edits were completed. Binary upload has not occurred; use of an existing API credential from a different app's protected backup requires explicit approval. Public review submission remains pending the native/privacy/screenshot gates above.

## Legal and app-review disclosure work

The website privacy/terms/deletion/safety documentation is prepared in `streamentry/golden-moments-web` PR #2, awaiting CI and qualified legal/privacy review before publication. This app PR adds a privacy, terms, safety and support entry accessible from the home guide and legacy settings with an offline-readable summary. **Do not mark legally cleared or App Review-ready.** Public paths are contingent on website PR deployment. Check final iOS/Android SDK manifests, traffic, permissions, Apple privacy nutrition labels, public support mailbox and required DPO details, existing medical claims, and actual device link behavior. The website publishes under a GitHub Pages project prefix. Apple Standard EULA remains the default, not an unreviewed custom EULA.

## iOS review candidate 1.3.0 build 6 (2026-10-19)

Prepared from `c3fcd03` plus the annotation-save busy-state regression fix. The
actual candidate passes 189 Flutter tests, strict analysis and 56 Python tests.
The signed Firebase-free IPA validates with Apple and processes as VALID.
Separate native iPhone/iPad iOS 18.5 sessions imported the two synthetic demo
photos through the real picker and exercised matching, viewing, comfort controls
and the included library. Twelve genuine store screenshots, originals, generation
prompts and hashes are committed under `assets/screenshots/en-US/`; all twelve
Apple asset deliveries completed and checksums/order were read back.

The owner requested review submission and US-English fallback; 17 obsolete draft
localizations were removed after a protected backup. The published 1.0 translations
were retained. Version 1.3.0 was manually released and is now READY_FOR_SALE. Its
review history and the pending physical-device, accessibility, caregiver, legal and
inherited asset-rights gates are recorded in [build 6 evidence](docs/release/app-store-1.3.0-build6.md).


## iOS 1.4.0 build 7 submission (2026-10-19)

PR #86 merged commit `7738d7f8b4407297086a30ec13f75acace976ddf` to sync iOS
plugin pods and the Xcode embed phase. Pinned Flutter analysis, all 430 Flutter
tests, 63 Python checks and metadata validation pass. The signed 1.4.0 build 7
IPA validates and processes as **VALID**. All 12 en-US screenshots are complete
and match their committed file checksums. App Store Connect reports
**WAITING_FOR_REVIEW** with automatic release selected after approval. The
release is submitted, not approved or publicly available. Physical-device,
screen-reader, caregiver, runtime privacy/legal and inherited asset-rights gates
remain pending. Full record: `docs/release/app-store-1.4.0-build7.md`.

## Android 1.4.0 API 36 resubmission (2026-10-20)

The Play Console policy page supplied by the maintainer showed an update in review with an API 36 target requirement. The production manifest now targets API 36. Version code 8 is built and signed with the replacement upload key; 430 Flutter tests, 64 Python tests, strict analysis, metadata validation, and a Pixel emulator smoke test on Android 16 passed. The AAB and checksums are in `output/release/android-1.4.0-api36-build8/`; detailed evidence is in [the Android release record](docs/release/android-1.4.0-api36-build8.md). Google Play upload and review submission remain pending: verify the replacement certificate in Play Console after its stated activation time, then upload and submit the candidate.

## iOS 1.4.0 publication confirmed (2026-10-21)

Live App Store Connect readback confirms version 1.4.0 is `READY_FOR_SALE` /
`READY_FOR_DISTRIBUTION` and downloadable. Build 7 is valid, review is complete,
and the approved automatic release has completed. The [release record](docs/release/app-store-1.4.0-build7.md)
links the current receipt to the earlier submission evidence. Android version
code 8 remains prepared locally; Play Console authentication and upload-key
certificate readback are still required before its upload and submission.

## Android 1.4.0 bundle accepted by Google Play (2026-10-21)

Using the built-in Browser, uploaded the signed version-code 8 AAB to a
production release named `1.4.0 (8)`. Play accepted its signing key and reports
target SDK 36. Corrected the outdated Advertising ID declaration to No; the Ads
declaration already says No. The release and phone screenshots are saved for
review, but submission is still blocked by a publishing check that calls the
saved declaration incomplete. Fresh checks completed with the same issue, and
a fresh page and explicit resave confirm No. Managed publishing is on.
The [Android release record](docs/release/android-1.4.0-api36-build8.md)
records the validation contradiction, delivery size and device-support warnings;
neither upload acceptance nor a saved rollout is a review submission or release.

## Today's activity and measurement without app analytics (2026-11-07)

Superseded in part on 2026-12-19: see "Anonymous usage statistics on by default (2026-12-19)" below. The Firebase removal still stands; the statement that the app stays free of all analytics no longer does.

Maintainer decision (2026-11-07): the app stays free of analytics SDKs. A request
to re-add Firebase Analytics was declined in favour of App Store Connect
Analytics and consented pilot diaries; the 2026-10-18 Firebase removal stands.
How to read DAU/WAU/MAU, D1/D7/D28 retention and the limits of each figure:
[measurement](docs/plan/measurement.md).

| Deliverable | Status |
| --- | --- |
| Today's activity card on Home (`lib/features/todays_activity/`): one existing activity per calendar day (Daily moment or Look together), "Something else" remembered for the day only, no counts or streaks, outlined Begin so Home keeps one filled button; off with `--dart-define=GM_TODAYS_ACTIVITY=false` | Implemented; unit and widget tests (rotation, persistence, damaged value, 200% text, Home navigation); simulator check pending at time of writing; new strings English only (other languages fall back to English) |
| Optional reminders (GM-038) | Already implemented 2026-10-30; reviewed, unchanged: opt-in, weekday + time, previous requests cancelled before rescheduling, calendar triggers follow the device time zone |
| Measurement guide and first experiment (baseline 4 weeks on 1.8.0, primary D7) | Documented; no data observed yet |

## Anonymous usage statistics on by default (2026-12-19)

Owner decision (2026-12-19): first-party usage telemetry, on by default with an
off switch, as part of setting up telemetry across their apps for analytics.
This supersedes the 2026-11-07 decision above that the app stays free of
analytics. Full record, limits and the list of changed statements:
[telemetry](docs/specs/telemetry.md). Branch `feat/telemetry-factory`, not
pushed or merged by the agent that wrote it.

| Deliverable | Status |
| --- | --- |
| Allowlisted lifecycle events to the RunLumi telemetry service (`lib/features/telemetry/`, vendored `packages/runlumi_telemetry`), iOS and Android only, app id `com.mindfulness.goldenmoments` | Implemented; 60 plus unit and widget tests pass; no device run, no signed build, no traffic capture |
| Switch "Share anonymous usage statistics" in Help and privacy and in the Home guide; on by default; off wipes queue and install id and stays off; hidden without build config | Implemented; widget tests at 200% text; no screen-reader or device review |
| Strings in all 116 ARB files and the store text in all 116 locales; privacy and store claims rewritten | English reviewed here; the 115 translations are machine drafts, unreviewed, and some are much longer than English |
| Android INTERNET permission; iOS privacy manifest (Product Interaction, Device ID, not linked, no tracking) | Implemented; App Store and Play labels must be entered by hand before release |
| Release build guard (`scripts/release_build.sh`, Gradle and Xcode checks) | Android failure checked with a real Gradle run; iOS script logic run with fake inputs; no iOS archive built |
| Translation gate `app-copy-coverage` | Red, as for earlier copy changes: it needs every changed key in all 185 registry codes, but the app ships 116 ARB files and 72 registry codes have none (see the exceptions recorded above). The 115 shipped locales and English are complete. |

## Shared picture library for app and website (2026-11-07)

| Deliverable | Status |
| --- | --- |
| One drawing library for both: 83 hand-coded drawings (33 originals given shade, shine and contact shadows; 50 new across kitchen, fruit, garden, animals, home, travel and sky) | Implemented; site tests check well-formed SVG, unique ids and the app copies' hashes |
| App starter activities (gentle game, Look together, Daily moment, Home preview) show the drawings instead of six Material icons | Implemented; 664 Flutter tests; iOS simulator checked Home and the gentle board |
| Names: English for all 83; the 33 originals keep their existing translations; the 50 new names fall back to English in other languages | Translation of the new names is not done |
| New mobile-only raster illustration names | 100 screen-reader labels are translated in the 44 app locales that already have all drawing names; 20 low-confidence locales keep the documented English fallback. Generated into `picture_library.g.dart`; machine translations are unreviewed. |
| Boards saved by earlier builds with icon ids (flower, cup, home, pet) still resume | Covered by the installed-data upgrade test |
| Website `/pictures/` gallery (English), linked from the footer | Implemented; production build and `check-site` pass with 0 errors |
| Rights | Drawn for this project in code; recorded as `shared-drawings` in `docs/specs/asset-provenance.json`, unreviewed by a person |

## Reminders that mean something (2026-11-07)

| Deliverable | Status |
| --- | --- |
| Reminders name the day's activity, framed for the time of day; Daily moment days list the three drawings it shows | Implemented; `test/features/reminders/reminder_plan_test.dart` |
| Planned afresh on every app open: none today, daily for 14 days, then weekly, nothing after 42 days | Implemented; planner and Home tests |
| Tapping a reminder opens the day's activity | Implemented (iOS delegate + channel); Home tests simulate the tap; not yet tried on a device |
| Reminder, Today's activity and menu strings in all 66 app languages | Machine translated, unreviewed (as with every other language) |

## App languages 66 → 114 (2026-11-13, machine-made and unreviewed)

Added Afrikaans, Bulgarian, Estonian, Lithuanian, Latvian, Belarusian, Bosnian, Welsh, Esperanto, Basque, Armenian, Icelandic, Georgian, Kazakh, Macedonian, Albanian, Serbian (Cyrillic), Galician, Irish, Sinhala, Norwegian Nynorsk, Norwegian (Bokmål, code `no`), Luxembourgish, Maltese, Scottish Gaelic, Frisian, Khmer, Kyrgyz, Tagalog, Haitian Creole, Kurdish (Kurmanji), Tajik, Lao, Yiddish, Latin, Occitan, Corsican, Faroese, Maori, Malagasy, Uyghur, Shona, Sesotho, Chichewa, Sanskrit, Quechua, Lingala and Bashkir. Attempts for Tigrinya, Tibetan, Dhivehi, Wolof, Luganda, Chuvash and Ossetian were dropped: their agents rated them NOT SHIPPABLE or borderline (garbled non-medical statement, calques, broken meanings, guessed health wording). Each has the app ARB (455 messages), picture-pack overlay, iOS `InfoPlist.strings` and project/Info.plist registration, Android locale config, store listing text (`metadata/i18n/<code>.json`) and a `release-status.json` entry (`unreviewed`). The forty-eight are listed in the site's low-confidence illustration set, so picture-name labels stay English. Each agent reported doubts (name shortened to the 30-character limit, tile and plural wording, self-chosen UI-label terms in release notes); native review is required before any claim of quality.

Checked on this head: `check_arb.py` on all forty, `pack_text.py --check`, `store_locales.py --check` (74 of 74), `release_metadata.py --check`, Python tests (113), `dart format`, `flutter analyze --fatal-infos --fatal-warnings`, `flutter test` (740 pass, 6 skipped), site vitest (1,869 pass). Not verified: CI on this head, any device or simulator run, App Store and Play state. Nothing was uploaded or submitted. The earlier push of five of these languages (adcb59ba) failed `release-metadata` and site `build` because the iOS, Android, store and site pieces were missing; this change completes them.

Correction (same day): sixteen of the new languages first kept the two U.S. helpline numbers (1-800) in `todayWornOutTry2` and `todayWornOutTry3` although the translator note says U.S. numbers stay English-only. Fifteen now use the generic "a dementia helpline in your country" wording; Norwegian labels the number as U.S.-only and adds a local alternative. Native review of those two tips is still needed.

## App languages 114 → 117 (2026-11-14, machine-made and unreviewed)

Added Interlingua, Ido and Aragonese, each with the app ARB (455 messages), picture-pack overlay, iOS `InfoPlist.strings` and registrations, Android locale config, store listing text and a `release-status.json` entry (`unreviewed`). Their agents rated them acceptable only as unreviewed machine translation, with terminology doubts recorded for reviewers. Northern Sami was dropped (its agent rated it NOT SHIPPABLE). Guarani was held back because the generated `lib/l10n/language_names.dart` has no entry for it (the generator skips a native name containing an apostrophe); that generator needs a fix first.

Checked on this head: `check_arb.py`, `pack_text.py --check`, `store_locales.py --check` (115/115), `release_metadata.py --check`, Python tests (113), `dart format`, `flutter analyze --fatal-infos --fatal-warnings`, `flutter test` (744 pass, 6 skipped), site vitest (1,871 pass). Not verified: CI on this head, any device or simulator run, App Store and Play state. Still not met: 185 languages (about 4,200 guide files and about 68 languages of app text remain).

## Reminder wording proposal (2026-11-28, document only)

[docs/retention/nudges.md](docs/retention/nudges.md) proposes 50 lines for the opt-in reminder and the Home hint, with rules for picking one on the device, in English plus ten languages (Spanish, Vietnamese, Japanese, Chinese Traditional and Simplified, German, French, Korean, Portuguese (Brazil), Italian). Model-written, unreviewed by native speakers. Nothing is implemented: no ARB strings, no change to `reminder_plan.dart`, no device check.

Checked: 550 lines counted by script (50 per language, slots match the English source, length caps, no exclamation marks or emoji, banned English words), relative links resolve, Python tests (150) and `release_metadata.py --check` pass. No Flutter run, because no code changed.

Maintainer decision 2026-11-28: allowed, because retention is too low. `docs/plan/README.md`, `docs/plan/detail.md` and DESIGN.md (Ethical retention, Reminders) now allow varied wording in the opt-in reminder and the Home hint; streaks and notes nobody turned on stay banned. No retention figure is recorded in the repo yet; record the App Store Connect Day 1/7/28 baseline before the change ships so its effect can be read. Next action: show 12 lines to five helpers in the reuse pilot and ask which would make them turn the reminder off.

## Nudges in the app, 1.11.0+15 (2026-11-28)

| Deliverable | Status |
| --- | --- |
| 50 reminder lines picked on the device: no repeat within 21 days, a skip line at most once a week, slow-down and last-note lines, lines for the day only when true | Implemented; `test/features/reminders/nudges_test.dart` |
| One line under Today's activity on Home, all platforms, no skip lines | Implemented; Home card test |
| Lines in all 118 app ARBs (116 with text; `pt` and `zh` fall back) | Machine-made, unreviewed: 10 by hand, 106 by Haiku agents |
| Version 1.11.0+15, release notes in all 115 listings | Done; `release_metadata.py --check` and `store_locales.py --check` pass |
| Device check, native review, store upload | Not done |

Checked on this branch: `dart format`, `flutter analyze --fatal-infos --fatal-warnings` (clean), `flutter test --coverage` (757 pass, 84.3% lines), Python tests (150), DESIGN.md lint 0/0, design-system tests. Flutter 3.47.7 on Linux; no iOS or Android build was made here.

Maintainer exception (2026-11-28, scoped to the nudge implementation PR only): merge with `app-copy-coverage` red, because the gate requires app files for 185 codes while the app ships 118, and five shipped locales are not in the registry. Every other check must be green. Fixing the gate itself is separate work.

Release: the maintainer runs it on their Mac; checklist in [docs/release/app-store-1.11.0-build15.md](docs/release/app-store-1.11.0-build15.md).

Background: the app-copy gate wants the changed keys in all 185 codes of `docs/languages.csv`, but the app has 118 language files and `fil`, `pt_BR`, `pt_PT`, `zh_Hans` and `zh_Hant` are not in the registry, so any app copy change fails it (same situation as PR #246, merged under a maintainer exception). The store release needs the signing keys and App Store Connect and Play API credentials, which live on the maintainer's Mac, not in this cloud session.

