---
version: alpha
name: Golden Moments
description: >-
  Warm, calm, adult picture activities that a caregiver and an older adult,
  including someone living with dementia, can enjoy together. A well-lit family
  album open on a kitchen table: parchment and linen surfaces, antique-gold
  actions, soft serif headlines, big pictures mounted like prints, plain words
  and nothing to fail. Dimensions are Flutter logical pixels (iOS points,
  Android dp, CSS px) and scale with the system or browser text size.
colors:
  primary: "#7A5600"
  primary-deep: "#5F4300"
  on-primary: "#FFFFFF"
  primary-container: "#FFE08A"
  on-primary-container: "#222222"
  accent: "#C99200"
  accent-pale: "#FFE9B0"
  accent-deep: "#F2C95C"
  secondary: "#16688C"
  on-secondary: "#FFFFFF"
  secondary-container: "#EEF5F8"
  secondary-outline: "#C7DBE5"
  background: "#FDF9F0"
  surface: "#F5EDE0"
  surface-raised: "#FFFDF7"
  surface-sunken: "#EADFCB"
  on-surface: "#222222"
  on-surface-variant: "#4F4539"
  # High contrast (Settings > Higher contrast): white paper and near-black ink.
  high-contrast-surface: "#FFFFFF"
  high-contrast-on-surface: "#111111"
  outline: "#7D7366"
  on-ink: "#F3EAD9"
  on-ink-variant: "#D9CFBD"
  on-ink-link: "#FFE9B0"
  shadow-ink: "#3C2C0A"
  success: "#256B29"
  on-success: "#FFFFFF"
  warning: "#8C4A00"
  on-warning: "#FFFFFF"
  error: "#B03127"
  on-error: "#FFFFFF"
  # ── Moments redesign tokens (moments-* prefix) ──────────────────────────
  # Legacy tokens above remain active until GM_REDESIGN becomes the default.
  # Player area – standard palette
  moments-player-scene-fade: "#13422C"
  moments-player-sheet: "#1E5A39"
  moments-player-sheet-texture: "#155332"
  moments-player-raised: "#13422C"
  moments-player-tile: "#0F2B18"
  moments-player-tile-edge: "#001A08"
  moments-player-selected: "#FFFFFF"
  moments-player-text-primary: "#FFFFFF"
  moments-player-text-secondary: "#FBF7E7"
  moments-player-text-on-light: "#0F2B18"
  moments-player-action-primary: "#FFD86C"
  moments-player-action-texture: "#F5CE62"
  moments-player-action-edge: "#F39430"
  moments-player-action-pressed: "#FFECAC"
  moments-player-action-label: "#0F2B18"
  moments-player-secondary-line: "#FBF7E7"
  moments-player-chip: "#1E5A39"
  moments-player-chip-edge: "#13422C"
  moments-player-matched-badge: "#FFD86C"
  moments-player-focus: "#FFD86C"
  moments-player-card-back: "#2C7444"
  # Player area – high-contrast overrides (only values that differ)
  moments-player-sheet-hc: "#13422C"
  moments-player-sheet-texture-hc: "#13422C"
  moments-player-raised-hc: "#0F2B18"
  moments-player-text-secondary-hc: "#FFFFFF"
  moments-player-action-primary-hc: "#FFECAC"
  moments-player-action-texture-hc: "#FFECAC"
  moments-player-action-pressed-hc: "#FFF7CE"
  moments-player-secondary-line-hc: "#FFFFFF"
  moments-player-chip-hc: "#13422C"
  moments-player-chip-edge-hc: "#0F2B18"
  # Carer area – standard palette (light, parchment-toned)
  moments-carer-bg: "#FBF7E7"
  moments-carer-surface: "#FFFFFF"
  moments-carer-text: "#0F2B18"
  moments-carer-text-secondary: "#4D4F3F"
  moments-carer-border: "#7C7C68"
  moments-carer-divider: "#E5DDBD"
  moments-carer-action: "#1E5A39"
  moments-carer-action-label: "#FFFFFF"
  moments-carer-focus: "#9B4900"
  moments-carer-selected-bg: "#EFFCE2"
  moments-carer-error: "#8F2D24"
  moments-carer-choice: "#F6E7B0"
  moments-carer-choice-pressed: "#EEDB97"
  moments-carer-choice-edge: "#E6D18A"
  # Carer area – high-contrast overrides (only values that differ)
  moments-carer-bg-hc: "#FFFFFF"
  moments-carer-text-hc: "#001A08"
  moments-carer-text-secondary-hc: "#373A2C"
  moments-carer-border-hc: "#4D4F3F"
  moments-carer-divider-hc: "#7C7C68"
  moments-carer-action-hc: "#13422C"
  moments-carer-focus-hc: "#0F2B18"
  moments-carer-selected-bg-hc: "#E0F6CB"
  moments-carer-error-hc: "#7A231B"
  moments-carer-choice-edge-hc: "#4D4F3F"
  # Feedback colours (shared across both areas)
  moments-fb-error-text: "#8F2D24"
  moments-fb-error-bg: "#FBEAE6"
  moments-fb-warning-text: "#5D2400"
  moments-fb-warning-bg: "#FFF7CE"
  moments-fb-info-text: "#274B76"
  moments-fb-info-bg: "#E6EEF8"
  # Home activity marks – the small landscape print on each tile
  moments-mark-mat: "#F4F8F1"
  moments-mark-sky: "#A9D19E"
  moments-mark-sun: "#D9602A"
  moments-mark-hill-back: "#4E8A50"
  moments-mark-hill-front: "#3B7444"
  # Foil – the one mark of a picture with its own sound and movement
  moments-foil-lilac: "#E9D4FF"
  moments-foil-pink: "#F6CDE8"
  moments-foil-cream: "#FFE7AA"
  moments-foil-mint: "#C8F3D6"
  moments-foil-sky: "#ACD9F9"
  moments-foil-sheen: "#5FBFAE"
  moments-foil-rim-white: "#F7FBFF"
  moments-foil-wash-violet: "#B07CFF"
  moments-foil-wash-pink: "#FF6FA8"
  moments-foil-wash-yellow: "#FFD84D"
  moments-foil-wash-green: "#6EE07A"
  moments-foil-wash-blue: "#4FC3F7"
typography:
  headline-hero:
    fontFamily: Fraunces
    fontSize: 56px
    fontWeight: 700
    lineHeight: 1.05
    letterSpacing: -0.015em
  headline-display:
    fontFamily: Fraunces
    fontSize: 32px
    fontWeight: 700
    lineHeight: 1.2
  headline-lg:
    fontFamily: Fraunces
    fontSize: 30px
    fontWeight: 700
    lineHeight: 1.2
  headline-md:
    fontFamily: Fraunces
    fontSize: 28px
    fontWeight: 700
    lineHeight: 1.25
  headline-sm:
    fontFamily: Fraunces
    fontSize: 24px
    fontWeight: 700
    lineHeight: 1.3
  title-lg:
    fontFamily: Fraunces
    fontSize: 24px
    fontWeight: 700
    lineHeight: 1.3
  title-md:
    fontFamily: Roboto
    fontSize: 20px
    fontWeight: 700
    lineHeight: 1.35
  title-sm:
    fontFamily: Roboto
    fontSize: 18px
    fontWeight: 700
    lineHeight: 1.35
  body-lg:
    fontFamily: Roboto
    fontSize: 20px
    fontWeight: 400
    lineHeight: 1.5
  body-md:
    fontFamily: Roboto
    fontSize: 18px
    fontWeight: 400
    lineHeight: 1.5
  body-sm:
    fontFamily: Roboto
    fontSize: 16px
    fontWeight: 400
    lineHeight: 1.5
  label-lg:
    fontFamily: Roboto
    fontSize: 20px
    fontWeight: 700
    lineHeight: 1.2
  label-md:
    fontFamily: Roboto
    fontSize: 18px
    fontWeight: 700
    lineHeight: 1.2
  label-sm:
    fontFamily: Roboto
    fontSize: 16px
    fontWeight: 700
    lineHeight: 1.2
  # ── Moments redesign type roles ─────────────────────────────────────────
  # iPhone size / iPad size / weight / family. Dynamic Type caps documented
  # in lib/design_system.dart (gmMCap*). Text floor: 17px (moments-small).
  moments-display:
    fontFamily: Charis SIL
    fontSize: 40px
    fontWeight: 700
    lineHeight: 1.08
  moments-title:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 28px
    fontWeight: 700
    lineHeight: 1.15
  moments-lead:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 24px
    fontWeight: 400
    lineHeight: 1.3
  moments-button:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 22px
    fontWeight: 700
    lineHeight: 1.0
  moments-label:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 19px
    fontWeight: 700
    lineHeight: 1.2
  moments-body:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 19px
    fontWeight: 400
    lineHeight: 1.35
  moments-small:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 17px
    fontWeight: 700
    lineHeight: 1.2
rounded:
  sm: 4px
  md: 8px
  lg: 16px
  xl: 28px
  full: 9999px
  # ── Moments redesign radii ───────────────────────────────────────────────
  moments-sheet: 48px
  moments-tile: 28px
  moments-tile-image: 20px
  moments-board-tile: 24px
  moments-board-tile-small: 18px
  moments-box: 24px
  moments-thumb: 20px
  moments-field: 16px
  moments-foil-frame: 40px
spacing:
  xs: 4px
  sm: 8px
  tile-gap: 12px
  md: 16px
  lg: 24px
  xl: 32px
  2xl: 48px
  mat: 6px
  target-min: 48px
  target-primary: 56px
  target-hero: 64px
  tile-min: 64px
  content-max: 720px
  wide-max: 1160px
  # ── Moments redesign spacing (4pt grid) ─────────────────────────────────
  moments-sheet-margin: 8px
  moments-sheet-inset: 24px
  moments-box-inset: 16px
  moments-stack-tight: 8px
  moments-stack: 12px
  moments-section: 20px
  moments-tile-gap: 12px
  moments-tile-inset: 8px
  moments-board-tile-inset: 4px
  moments-board-gap-dense: 8px
  moments-board-tile-min: 56px
  moments-board-badge: 28px
  moments-chip-inset-x: 16px
  moments-ledge: 4px
  moments-button-gap: 10px
  moments-home-bar-room: 33px
  moments-heart: 44px
  moments-button-max-width: 400px
  moments-sheet-max-width: 640px
  # ── Moments iPad layouts ───────────────────────────────────────────────
  moments-tablet-min: 600px
  moments-split-min: 820px
  moments-tablet-sheet-width: 560px
  moments-tablet-side-column: 480px
  moments-form-max-width: 600px
  moments-idea-column: 300px
  moments-tablet-tile-max-portrait: 320px
  moments-tablet-tile-max-landscape: 280px
  moments-carer-list-width: 380px
  moments-carer-current-bar: 4px
  moments-theme-picture-min: 60px
  moments-theme-picture-target: 88px
  moments-theme-name-min: 46px
  moments-carer-nav-height: 60px
  # ── Moments first-run choice card ──────────────────────────────────────
  moments-choice-min-height: 128px
  moments-choice-figure: 148px
  moments-interest-photo: 104px
  moments-style-photo: 120px
  # ── Moments loading screen ─────────────────────────────────────────────
  moments-loading-mark-phone: 104px
  moments-loading-mark-tablet-portrait: 136px
  moments-loading-mark-tablet-landscape: 120px
  moments-loading-name-bottom-phone: 166px
  moments-loading-name-bottom-tablet-portrait: 199px
  moments-loading-name-bottom-tablet-landscape: 199px
  moments-pulse-dot: 8px
components:
  screen-high-contrast:
    backgroundColor: "{colors.high-contrast-surface}"
    textColor: "{colors.high-contrast-on-surface}"
    typography: "{typography.body-lg}"
  button-hero:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    typography: "{typography.label-lg}"
    rounded: "{rounded.full}"
    height: 64px
    padding: 24px
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    typography: "{typography.label-lg}"
    rounded: "{rounded.full}"
    height: 56px
    padding: 24px
  button-primary-pressed:
    backgroundColor: "{colors.primary-deep}"
    textColor: "{colors.on-primary}"
    typography: "{typography.label-lg}"
    rounded: "{rounded.full}"
    height: 56px
    padding: 24px
  button-secondary:
    backgroundColor: "{colors.background}"
    textColor: "{colors.primary}"
    typography: "{typography.label-lg}"
    rounded: "{rounded.full}"
    height: 56px
    padding: 24px
  button-tertiary:
    backgroundColor: "{colors.background}"
    textColor: "{colors.primary}"
    typography: "{typography.label-lg}"
    rounded: "{rounded.full}"
    height: 56px
    padding: 16px
  tile:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.on-surface}"
    rounded: "{rounded.lg}"
    size: 64px
    padding: 8px
  tile-selected:
    backgroundColor: "{colors.primary-container}"
    textColor: "{colors.on-primary-container}"
    rounded: "{rounded.lg}"
  tile-matched:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.primary}"
    rounded: "{rounded.lg}"
  tile-hidden:
    backgroundColor: "{colors.surface-sunken}"
    textColor: "{colors.on-surface-variant}"
    rounded: "{rounded.lg}"
  badge-match:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    rounded: "{rounded.full}"
    size: 36px
  print:
    backgroundColor: "{colors.surface-raised}"
    textColor: "{colors.on-surface}"
    rounded: "{rounded.md}"
    padding: 6px
  chip:
    backgroundColor: "{colors.background}"
    textColor: "{colors.on-surface}"
    typography: "{typography.label-md}"
    rounded: "{rounded.md}"
    height: 48px
  chip-selected:
    backgroundColor: "{colors.primary-container}"
    textColor: "{colors.on-primary-container}"
  card:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.on-surface}"
    rounded: "{rounded.lg}"
    padding: 16px
  notice:
    backgroundColor: "{colors.secondary-container}"
    textColor: "{colors.on-surface}"
    typography: "{typography.body-md}"
    rounded: "{rounded.lg}"
    padding: 16px
  sheet:
    backgroundColor: "{colors.background}"
    textColor: "{colors.on-surface}"
    rounded: "{rounded.xl}"
    padding: 24px
  dialog:
    backgroundColor: "{colors.background}"
    textColor: "{colors.on-surface}"
    typography: "{typography.body-lg}"
    rounded: "{rounded.xl}"
    padding: 24px
  app-bar:
    backgroundColor: "{colors.background}"
    textColor: "{colors.on-surface}"
    typography: "{typography.title-lg}"
    height: 64px
  snackbar:
    backgroundColor: "{colors.on-surface}"
    textColor: "{colors.on-ink}"
    typography: "{typography.body-md}"
    rounded: "{rounded.md}"
  footer:
    backgroundColor: "{colors.on-surface}"
    textColor: "{colors.on-ink}"
    typography: "{typography.body-md}"
    padding: 48px
  ornament:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.on-surface}"
    rounded: "{rounded.full}"
  tape:
    backgroundColor: "{colors.accent-pale}"
    rounded: "{rounded.sm}"
    height: 22px
  breathing-circle:
    backgroundColor: "{colors.accent-deep}"
    textColor: "{colors.on-surface}"
    rounded: "{rounded.full}"
    size: 300px
  notice-outline:
    backgroundColor: "{colors.secondary-outline}"
    height: 1px
  footer-link:
    backgroundColor: "{colors.on-surface}"
    textColor: "{colors.on-ink-link}"
    typography: "{typography.body-md}"
  footer-fine-print:
    backgroundColor: "{colors.on-surface}"
    textColor: "{colors.on-ink-variant}"
    typography: "{typography.body-sm}"
  shadow:
    backgroundColor: "{colors.shadow-ink}"
  status-success:
    backgroundColor: "{colors.success}"
    textColor: "{colors.on-success}"
    typography: "{typography.label-sm}"
    rounded: "{rounded.md}"
  status-warning:
    backgroundColor: "{colors.warning}"
    textColor: "{colors.on-warning}"
    typography: "{typography.label-sm}"
    rounded: "{rounded.md}"
  status-error:
    backgroundColor: "{colors.error}"
    textColor: "{colors.on-error}"
    typography: "{typography.label-sm}"
    rounded: "{rounded.md}"
  # ── Moments redesign components (GM_REDESIGN=true) ───────────────────────
  # Player area – standard palette (bg/text pairs verified ≥4.5:1)
  moments-player-sheet:
    backgroundColor: "{colors.moments-player-sheet}"
    textColor: "{colors.moments-player-text-primary}"
    rounded: "{rounded.moments-sheet}"
    padding: 24px
  moments-player-texture:
    backgroundColor: "{colors.moments-player-sheet-texture}"
    textColor: "{colors.moments-player-text-secondary}"
    rounded: "{rounded.moments-sheet}"
  moments-player-scene:
    backgroundColor: "{colors.moments-player-scene-fade}"
    textColor: "{colors.moments-player-secondary-line}"
  moments-player-action:
    backgroundColor: "{colors.moments-player-action-primary}"
    textColor: "{colors.moments-player-action-label}"
    rounded: "{rounded.moments-box}"
    height: 64px
  moments-player-action-pressed:
    backgroundColor: "{colors.moments-player-action-pressed}"
    textColor: "{colors.moments-player-chip}"
    rounded: "{rounded.moments-box}"
  moments-player-chip-slot:
    backgroundColor: "{colors.moments-player-chip-edge}"
    textColor: "{colors.moments-player-matched-badge}"
    rounded: "{rounded.moments-box}"
    height: 56px
  # Player area – structural surface tokens (single backgroundColor, no contrast check)
  moments-player-raised:
    backgroundColor: "{colors.moments-player-raised}"
  moments-player-on-light:
    backgroundColor: "{colors.moments-player-text-on-light}"
  moments-player-tile:
    backgroundColor: "{colors.moments-player-tile}"
    rounded: "{rounded.moments-tile}"
    size: 120px
  moments-player-tile-edge:
    backgroundColor: "{colors.moments-player-tile-edge}"
  moments-player-card-back:
    backgroundColor: "{colors.moments-player-card-back}"
    rounded: "{rounded.moments-tile-image}"
  moments-player-selected:
    backgroundColor: "{colors.moments-player-selected}"
  moments-player-focus-ring:
    backgroundColor: "{colors.moments-player-focus}"
  moments-player-action-texture:
    backgroundColor: "{colors.moments-player-action-texture}"
  moments-player-action-edge:
    backgroundColor: "{colors.moments-player-action-edge}"
  # Player area – high-contrast overrides
  moments-player-sheet-hc:
    backgroundColor: "{colors.moments-player-sheet-hc}"
    textColor: "{colors.moments-player-text-secondary-hc}"
    rounded: "{rounded.moments-sheet}"
  moments-player-raised-hc:
    backgroundColor: "{colors.moments-player-raised-hc}"
    textColor: "{colors.moments-player-action-primary-hc}"
  moments-player-sheet-texture-hc:
    backgroundColor: "{colors.moments-player-sheet-texture-hc}"
  moments-player-action-texture-hc:
    backgroundColor: "{colors.moments-player-action-texture-hc}"
  moments-player-action-pressed-hc:
    backgroundColor: "{colors.moments-player-action-pressed-hc}"
  moments-player-secondary-line-hc:
    backgroundColor: "{colors.moments-player-secondary-line-hc}"
  moments-player-chip-hc:
    backgroundColor: "{colors.moments-player-chip-hc}"
    rounded: "{rounded.moments-box}"
    height: 56px
  moments-player-chip-edge-hc:
    backgroundColor: "{colors.moments-player-chip-edge-hc}"
  # Carer area – standard palette
  moments-carer-bg:
    backgroundColor: "{colors.moments-carer-bg}"
    textColor: "{colors.moments-carer-text}"
    rounded: "{rounded.moments-sheet}"
  moments-carer-surface:
    backgroundColor: "{colors.moments-carer-surface}"
    textColor: "{colors.moments-carer-text-secondary}"
  moments-carer-action:
    backgroundColor: "{colors.moments-carer-action}"
    textColor: "{colors.moments-carer-action-label}"
    rounded: "{rounded.moments-box}"
    height: 56px
  moments-carer-border:
    backgroundColor: "{colors.moments-carer-border}"
  moments-carer-divider:
    backgroundColor: "{colors.moments-carer-divider}"
  moments-carer-focus:
    backgroundColor: "{colors.moments-carer-focus}"
  moments-carer-selected-bg:
    backgroundColor: "{colors.moments-carer-selected-bg}"
  moments-carer-error:
    backgroundColor: "{colors.moments-carer-error}"
  # First-run "Who will play?" card: cream-gold, a gold-brown line and ledge
  moments-carer-choice:
    backgroundColor: "{colors.moments-carer-choice}"
    textColor: "{colors.moments-carer-text}"
    rounded: "{rounded.moments-tile}"
    height: 128px
  moments-carer-choice-pressed:
    backgroundColor: "{colors.moments-carer-choice-pressed}"
    textColor: "{colors.moments-carer-text}"
  moments-carer-choice-edge:
    backgroundColor: "{colors.moments-carer-choice-edge}"
  # Carer area – high-contrast overrides
  moments-carer-bg-hc:
    backgroundColor: "{colors.moments-carer-bg-hc}"
    textColor: "{colors.moments-carer-text-hc}"
    rounded: "{rounded.moments-sheet}"
  moments-carer-focus-hc:
    backgroundColor: "{colors.moments-carer-selected-bg-hc}"
    textColor: "{colors.moments-carer-text-secondary-hc}"
  moments-carer-border-hc:
    backgroundColor: "{colors.moments-carer-border-hc}"
  moments-carer-divider-hc:
    backgroundColor: "{colors.moments-carer-divider-hc}"
  moments-carer-action-hc:
    backgroundColor: "{colors.moments-carer-action-hc}"
    rounded: "{rounded.moments-box}"
    height: 56px
  moments-carer-focus-color-hc:
    backgroundColor: "{colors.moments-carer-focus-hc}"
  moments-carer-error-hc:
    backgroundColor: "{colors.moments-carer-error-hc}"
  moments-carer-choice-edge-hc:
    backgroundColor: "{colors.moments-carer-choice-edge-hc}"
  # Feedback colours (shared across both areas)
  moments-fb-error:
    backgroundColor: "{colors.moments-fb-error-bg}"
    textColor: "{colors.moments-fb-error-text}"
    rounded: "{rounded.moments-box}"
  moments-fb-warning:
    backgroundColor: "{colors.moments-fb-warning-bg}"
    textColor: "{colors.moments-fb-warning-text}"
    rounded: "{rounded.moments-box}"
  moments-fb-info:
    backgroundColor: "{colors.moments-fb-info-bg}"
    textColor: "{colors.moments-fb-info-text}"
    rounded: "{rounded.moments-box}"
  moments-mark-print:
    backgroundColor: "{colors.moments-mark-mat}"
  moments-mark-sky:
    backgroundColor: "{colors.moments-mark-sky}"
  moments-mark-sun:
    backgroundColor: "{colors.moments-mark-sun}"
  moments-mark-hill-back:
    backgroundColor: "{colors.moments-mark-hill-back}"
  moments-mark-hill-front:
    backgroundColor: "{colors.moments-mark-hill-front}"
  moments-foil-edge:
    backgroundColor: "{colors.moments-foil-cream}"
    rounded: "{rounded.moments-foil-frame}"
  moments-foil-sheen:
    backgroundColor: "{colors.moments-foil-sheen}"
  moments-foil-band-lilac:
    backgroundColor: "{colors.moments-foil-lilac}"
  moments-foil-band-pink:
    backgroundColor: "{colors.moments-foil-pink}"
  moments-foil-band-mint:
    backgroundColor: "{colors.moments-foil-mint}"
  moments-foil-band-sky:
    backgroundColor: "{colors.moments-foil-sky}"
  moments-foil-scene-card:
    backgroundColor: "{colors.moments-foil-rim-white}"
    rounded: "{rounded.moments-tile}"
  moments-foil-wash-violet:
    backgroundColor: "{colors.moments-foil-wash-violet}"
  moments-foil-wash-pink:
    backgroundColor: "{colors.moments-foil-wash-pink}"
  moments-foil-wash-yellow:
    backgroundColor: "{colors.moments-foil-wash-yellow}"
  moments-foil-wash-green:
    backgroundColor: "{colors.moments-foil-wash-green}"
  moments-foil-wash-blue:
    backgroundColor: "{colors.moments-foil-wash-blue}"
---

# Golden Moments design system

This file is the design contract for every screen, web page, store asset and agent-written change. It follows the open [DESIGN.md format](https://github.com/google-labs-code/design.md): the YAML tokens above are normative, and the prose explains how to apply them. Code implements the tokens twice, one to one:

| Surface | Implementation | Validate with |
| --- | --- | --- |
| Flutter app (iOS, Android, web build) | `lib/design_system.dart`: `gm…` constants and `gmBuildTheme()` | `flutter test test/design_system_test.dart` |
| Website (`site/`, Astro) | `site/src/styles/tokens.css`: `--gm-*` custom properties, then `base.css` and `components.css` | `pnpm --dir site verify` |
| This file | — | `npx @google/design.md lint DESIGN.md` (0 errors, 0 warnings) |

If code and this file disagree, fix one of them in the same change. Dimensions are logical pixels, which are iOS points, Android dp or CSS px. Type sizes are the size at 100% system text, and they grow with the user's text-size setting; on the web they are `rem` so they follow the browser's text size too.

## Overview

**Promise.** A caregiver can hand over the phone or tablet, tap once, and share a comfortable picture activity with an adult they love. No explanation is needed and nothing can be failed.

**Two people, one screen.**

| Person | Context | Design consequence |
| --- | --- | --- |
| The *player*: an adult, often 70–95, who may be living with dementia | Presbyopia, lower contrast sensitivity, a yellowing lens that blurs blue/green/violet differences, tremor or arthritis, hearing loss, reduced working memory, low confidence with apps | Large, plain targets, recognition over recall, one decision per moment, nothing timed, no penalty, no childish tone |
| The *setter*: a family member or care professional | Busy and often anxious. Sets up photos, chooses the comfort level and sits alongside. On the website, reads guides late at night on a phone | Setup is explicit and reversible. Privacy is clear. They can switch to an easier mode in one tap, with no settings maze. Pages read like a trusted magazine, not a clinic or a casino |

### Atmosphere

The direction is **Golden Hour**: a well-lit family album open on a kitchen table in late-afternoon sun. Everything follows from that picture.

| Album quality | What it means on screen |
| --- | --- |
| Paper, not glass | Opaque parchment and linen surfaces with hairlines. No translucency, blur, glass or pure white glare (one exception: the soft blur of a scene picture under the status bar, see Home picture and scene shades) |
| Prints, not thumbnails | Every picture is *mounted*: a print-white mat with a hairline edge, inside a linen card or tile, with softly rounded corners |
| Warm light | One sunlit glow (`primary-container` at about 60%) may sit in a hero corner. Shadows, where they exist, are warm umber (`shadow-ink`), never grey or black |
| Handwritten titles, printed captions | Headlines and large titles are **Fraunces**, a soft old-style serif. Everything that is *read*, from body text to buttons, is **Roboto**. Two families, never a third |
| Gold leaf, used sparingly | One antique-gold action color carries every action. Brighter golds are ornament: a dot before an eyebrow, a tape strip, a glow, the sunrise rule |
| Unhurried | Spacing breathes, motion is short and eased, and nothing moves on its own |

It is **not** a casino (no confetti, streaks or countdowns), **not** a clinic (no scores, brain ages, medical badges or blue clinical chrome) and **not** a children's game (no cartoon praise, sing-song copy or emoji rewards).

### Signature details

Use these consistently; they are what makes a screen recognizably Golden Moments.

1. **The mounted print.** A picture sits on a `surface-raised` mat with a 1px `surface-sunken` hairline, inset `mat` (6px) around the picture, which has `rounded.sm` corners; the mat has `rounded.md` corners and sits `sm` inside its linen card or tile. App: `GmMountedPicture`. Web: `.game-card__print`, `.print`, `.target__print`.
2. **The sunrise rule.** A 4px line that runs pale to deep gold (`accent-pale` → `accent` → `primary`) along the top of the website header, and a 4px `accent` rule along the top of the ink footer. Decorative; it never carries meaning and is never the only outline of a control.
3. **The golden-hour glow.** One soft radial `primary-container` glow at about 60%, in one corner of a hero or call-to-action band. Ink stays ≥13:1 on it, so text may sit over it. Never more than one glow per screen, never behind a picture tile.
4. **Hairlines, not boxes.** Groups are separated by a 1px `surface-sunken` line or a tone change (parchment to linen), not by borders around everything. Only controls and tiles get a `outline` border, so a border *means* "you can tap this".
5. **Serif headline, sans everything else.** A Fraunces headline over Roboto body text, with generous space between them, is the typographic signature. Never set a button, chip, label or paragraph in Fraunces.
6. **Big numerals.** Where a step or count is shown (How it works), the numeral is Fraunces at `headline-hero` size in `primary`, over a 3px ink rule.

**Principles,** in priority order when they conflict:

1. **Nothing to fail.** There is no clock, score, penalty, lives or forced recall. A mismatch is a neutral pause, and stopping halfway is a good outcome.
2. **One tap to a good moment.** The first activity starts from the home screen with no account, download, tutorial or permission prompt.
3. **Recognition over recall.** Pictures stay visible by default. Every icon has a word. Controls stay in the same place on every screen.
4. **Big, plain, steady.** Large type, large targets, high contrast, opaque surfaces and little motion. Text scaling never breaks the layout.
5. **Calm feedback.** Every tap gets an immediate, visible response. Celebration is a warm sentence, not fireworks.
6. **Adult dignity.** Use concrete, respectful language. Prompts invite conversation and never quiz names.
7. **Private by default.** Only photos the setter explicitly selects are used. They are copied, stay on the device and are never uploaded. The app sends only anonymous usage statistics (never anything written or chosen), with a switch in Help and privacy.
8. **An easy way out.** "Done for now" and Back are always visible. Every destructive action asks first.
9. **Beautiful because it is calm.** Beauty here comes from proportion, warmth, type and restraint, never from effects. If a flourish would cost legibility, contrast or stillness, it is cut.

Evidence base, with confidence:

- *High:* WCAG 2.2 contrast and target-size criteria, and Apple HIG and Material accessibility guidance.
- *Moderate:* systematic reviews of age-friendly mobile design, which point to simplified navigation, enlarged text and targets, and error tolerance.
- *Low to moderate:* dementia-specific touchscreen guidance. Studies are small, and errorless designs help often but are not proven superior.

Treat this file as a usability standard, not a clinical claim.

## Colors

The palette is "Golden Hour": warm parchment surfaces, near-black ink and one antique-gold action color, with a small gold ramp for ornament and light. Bright gold is decoration only. Measured on parchment (`#FDF9F0`), Honey `#C99200` scores 2.6:1, below the 3:1 floor even for large text and outlines.

### Surfaces and ink

| Token | Name | Hex | Use | Contrast |
| --- | --- | --- | --- | --- |
| `background` | Parchment | `#FDF9F0` | Page, sheet and dialog background | — |
| `surface` | Linen | `#F5EDE0` | Tiles, cards, grouped content, alternating page bands | Ink on it: 13.7:1 |
| `surface-raised` | Print White | `#FFFDF7` | The mat of a mounted print; the answer box and the step numeral disc on the web | Ink: 15.6:1; `primary`: 6.5:1; `outline`: 4.6:1 |
| `surface-sunken` | Oat | `#EADFCB` | Hidden-tile backs, pressed wells, hairlines and picture placeholders | Ink on it: 12.1:1 |
| `on-surface` | Ink | `#222222` | All primary text and icons. Also the one dark surface: the website footer, snackbars and tooltips | 15:1 on background |
| `on-surface-variant` | Walnut | `#4F4539` | Secondary text, captions, helper text and calm empty-state icons | 8.1:1 on surface; 7.1:1 on surface-sunken; 9.4:1 on print white |
| `outline` | Driftwood | `#7D7366` | Resting tile and card borders, and dividers that identify a control | 4.0:1 on surface (≥3:1 non-text) |
| `on-ink` | Parchment on Ink | `#F3EAD9` | Reading text on an ink surface | 13.3:1 on ink |
| `on-ink-variant` | Oat on Ink | `#D9CFBD` | Fine print and dividers on an ink surface | 10.3:1 on ink |
| `on-ink-link` | Sunlit on Ink | `#FFE9B0` | Links on an ink surface | 13.3:1 on ink |
| `shadow-ink` | Umber | `#3C2C0A` | The only shadow tint, at 8–18% opacity | — |

### Gold

| Token | Name | Hex | Use | Contrast |
| --- | --- | --- | --- | --- |
| `primary` | Antique Gold | `#7A5600` | Action fills, button text, focus and selection outlines, links, big numerals | 6.7:1 with white; 6.3:1 on background; 5.7:1 on surface |
| `primary-deep` | Deep Antique | `#5F4300` | Pressed and hovered fills, the 2px ledge under a filled web button | 9.2:1 with white; 8.7:1 on background |
| `primary-container` | Sunlit Gold | `#FFE08A` | Selected chip or tile fills, gentle highlights, the glow (at about 60%), text selection on the web | Ink on it: 12.3:1; `primary` on it: 5.2:1 |
| `accent-pale` | Sunlit Pale | `#FFE9B0` | The pale start of the sunrise rule and the breathing circle; tape strips | Decorative (1.1:1 on background) |
| `accent-deep` | Sunlit Deep | `#F2C95C` | The warm centre of the breathing circle and glows | Decorative (1.5:1 on background) |
| `accent` | Honey | `#C99200` | Eyebrow dots, hidden-tile frame, the footer rule and illustration fills: **never text or the only outline** | Decorative (2.6:1 on background) |

### Information and status

| Token | Name | Hex | Use | Contrast |
| --- | --- | --- | --- | --- |
| `secondary` | Sapphire | `#16688C` | Informational accents, the "Daily" badge and notice icons | 6.2:1 with white; 5.6:1 on `secondary-container` |
| `secondary-container` | Sky | `#EEF5F8` | Informational notice and research-band fills | Ink on it: 14.4:1 |
| `secondary-outline` | Sky Line | `#C7DBE5` | Borders of those notices, with a 6–8px `secondary` left rule | Decorative |
| `success` | Fern | `#256B29` | "Ready" or "saved" status (icon + word) | 6.5:1 with white; 5.6:1 on surface |
| `warning` | Amber Clay | `#8C4A00` | "Needs attention" status (icon + word) | 6.8:1 with white |
| `error` | Brick | `#B03127` | Destructive confirmations and real failures only | 6.3:1 with white; 5.5:1 on surface |

Derived values with no token of their own: the **scrim** behind dialogs and sheets is `on-surface` at 50%; the **glow** is `primary-container` at about 60%; **shadows** are `shadow-ink` at 8–18%.

Rules:

- **Target AAA where it is cheap.** Body text is ≥7:1 (ink gives 13–15:1). Every text pair meets WCAG AA 4.5:1. Control boundaries and state indicators meet 3:1.
- **Color is never the only signal.** Selection adds a 4px border. A match adds a check badge plus its spoken state. Status adds an icon and a word.
- **Difficulty is not a status.** Never color difficulty green, orange or red, because "hard" is not "danger". Difficulty chips are neutral.
- **Red means a real problem.** A mismatch is not an error. Do not show it in red, shake it or play a buzzer.
- **Avoid hue-only distinctions** between blue, green and violet. Aging lenses compress them.
- **No pure white pages** (glare) and no pure black text. Use parchment and ink. Print White exists for the small mat around a picture, never for a page.
- **One warm family.** Every neutral leans warm, every shadow is umber, and the one cool color (Sapphire) is reserved for information so it stays meaningful.
- **Light only, no dark mode.** Dark ink on warm paper is the most legible pairing for aging eyes, and one verified palette is safer than two. `gmBuildTheme()` builds the only theme and the app sets `ThemeMode.light`. Android has no `values-night`/`drawable-night` resources and sets `forceDarkAllowed=false` (MIUI forced a black background, #18). iOS sets `UIUserInterfaceStyle=Light`, and the web declares `color-scheme: only light`. Do not add dark tokens or night resources.

## Typography

Two bundled families, so text renders the same offline on every platform and still scales with the user's text size:

| Family | Role | Files | Why |
| --- | --- | --- | --- |
| **Fraunces** Bold 700 | Headlines and large titles (`headline-*`, `title-lg`) | App: `assets/fonts/Fraunces-Bold.ttf`. Web: `site/public/fonts/fraunces-latin-700-normal.woff2`. Both are one static instance of the variable font (weight 700, optical size 48, SOFT 50, WONK 0), subset to Latin, so the app and the website draw the identical letterforms | A soft old-style serif with the warmth of a printed album title. Optical size 48 keeps hairlines sturdy for aging eyes; WONK off keeps letters conventional and recognizable |
| **Roboto** 400 / 500 / 700 | Everything that is read: body, labels, buttons, chips, small titles, captions | App: `assets/fonts/Roboto-*.ttf`. Web: `site/public/fonts/roboto-latin-*.woff2` | Large x-height, open apertures and even color at 16–20px |

Use only the bundled weights (Fraunces 700; Roboto 400, 500, 700). Name the family in every style so component text never falls back to another font; Fraunces styles list Roboto as their fallback.

| Token | Flutter role | Family / size / weight | Use |
| --- | --- | --- | --- |
| `headline-hero` | — (web only) | Fraunces 56 / 700, tracking −0.015em | The website hero title and the big step numerals. The web clamps it between 38 and 68px with the viewport |
| `headline-display` | `displayLarge` | Fraunces 32 / 700 | Rare hero words in the app |
| `headline-lg` | `headlineLarge` | Fraunces 30 / 700 | Reserved |
| `headline-md` | `headlineMedium` | Fraunces 28 / 700 | Home greeting, one per screen; website `h1` on inner pages (clamped 34–46px) |
| `headline-sm` | `headlineSmall` | Fraunces 24 / 700 | Section, sheet, dialog and empty-state titles; website `h2` (clamped 26–34px) |
| `title-lg` | `titleLarge` | Fraunces 24 / 700 | App bar titles, pack and card titles; website `h3` |
| `title-md` | `titleMedium` | Roboto 20 / 700 | List titles, FAQ questions, small card titles |
| `title-sm` | `titleSmall` | Roboto 18 / 700 | Small group labels |
| `body-lg` | `bodyLarge` | Roboto 20 / 400 | **Default reading text** and instructions |
| `body-md` | `bodyMedium` | Roboto 18 / 400 | Secondary paragraphs and helper text |
| `body-sm` | `bodySmall` | Roboto 16 / 400 | Captions and metadata. **Floor for any text** |
| `label-lg` | `labelLarge` | Roboto 20 / 700 | Button labels |
| `label-md` | `labelMedium` | Roboto 18 / 700 | Chips, navigation and tab labels, eyebrows |
| `label-sm` | `labelSmall` | Roboto 16 / 700 | Badges and status pills |

Rules:

- **Nothing below 16px** at 100% text size, including badges, tab labels and progress text.
- **Fraunces is never smaller than 24px** and never carries a control label, a chip, a caption or a paragraph. If a title must shrink below 24, it becomes `title-md` in Roboto.
- **Text follows the phone's text size from 100% to 200%** (`gmTextScaleBuilder`; maintainer decision, 2026-11-11). Larger accessibility sizes show at 200%, because at about 310% single words broke across lines on a phone; smaller sizes show at 100%, the 16px floor. Never fix text at one size, and never clamp inside a screen. Layouts must work at 200%: wrap, scroll or reflow. Never truncate a button label or instruction. Truncation is allowed only for long pack titles, at two or more lines.
- Use sentence case everywhere. **No ALL-CAPS** words or labels, because capitals remove word shape. No italics for paragraphs. Weight is never below 400.
- **Tracking stays open.** Letter spacing is 0 everywhere except the web hero, where Fraunces may tighten to −0.015em above 38px. Never tighten body or label text.
- Left-align reading text. Center only short one-line titles in dialogs or empty states.
- Keep the measure to about 60–70 characters per line with the `content-max` 720px column. Ledes may run to 38em in a lighter Walnut.
- Keep text out of images. Every word on screen is live text so it scales and is read aloud.
- Use theme roles (`Theme.of(context).textTheme.*`) and CSS custom properties, not `TextStyle(fontSize: …)` or `font-size: 17px` literals.

## Layout

- **Spacing scale:** `xs` 4, `sm` 8, `tile-gap` 12, `md` 16, `lg` 24 (screen gutter), `xl` 32 (section break), `2xl` 48 (page section on the web), `mat` 6 (the print mat). Rhythm comes from using the far ends of the scale together: a tight `sm` between a title and its lede, then a generous `xl` or `2xl` before the next group. Avoid uniform padding everywhere.
- **One column, centered, ≤720px wide** on every app screen, including iPad, landscape and Android tablets and foldables. Extra width becomes margin, not a denser layout. The one exception is the tile grid, which may use three columns at ≥600px when there are six or more tiles.
- **The website** uses the same 720px reading column for articles and games, and a `wide-max` 1160px frame for the hero, card grids and bands. Gutters are 16px, 24px from 600px. Wide screens get margin and breathing room, never more columns of text.
- **Reading order is action order:** title, then one sentence of guidance, then the single primary action, then secondary actions, then fine print. Each screen has exactly one primary (filled) button.
- **Everything scrolls.** Wrap screen bodies in a scroll view so 200% text, landscape and split-screen never clip essential content. Avoid fixed heights on anything that holds text.
- **Respect safe areas and edge-to-edge** (Android 15+ draws behind system bars; iPhone has the notch and home indicator). Use `SafeArea` and keep targets out of the gesture zones.
- **Rotation and resizing are supported.** Android 16 ignores orientation locks on large screens, so every screen must reflow at any size class.
- **Placement is consistent:** Back stays top-left, help (ⓘ) top-right, and "Done for now" or "Close" is the last item on the screen. Controls never move between turns of a game.
- **Tile grid:** two columns on phones, aspect ratio about 1.1. The gap is `tile-gap`. Use the **largest tiles that fit the whole board on one screen** (`gmBoardColumns`), because scrolling a memory board forces the player to remember what has gone out of view. Tiles never drop below `tile-min` (64px, well above the 48px target minimum); only a board that cannot fit at that size scrolls. The gentle board's four tiles are far larger.
- **Page bands on the web** alternate parchment and linen, separated by a 1px Oat hairline, so a long page reads as chapters. A band holds one idea and one heading.

## Elevation & Depth

Hierarchy comes from **tone, hairlines and mounting, not shadows**. Pages are parchment. Tiles and cards are linen, with a 1px Driftwood border, or a 4px Antique Gold border when selected. Inside them, a picture sits on a Print White mat, which is the one step *up* from the page. Elevation is limited to 0 for content, 2 for raised cards and 8 for dialogs and sheets. Do not stack shadows.

Where a shadow exists, it is **warm umber** (`shadow-ink`), never grey or black:

| Name | Use | Spec |
| --- | --- | --- |
| Raised | A hovered web card, the answer box, the hero note | `0 1px 2px` umber 10% + `0 6px 18px` umber 8% |
| Print | A photo print lying on the page (hero album) | `0 2px 3px` umber 14% + `0 12px 28px` umber 14% |
| Hairline | The mat of a mounted print on the web | `0 1px 2px` umber 18% |
| Modal | Dialogs and sheets in the app | Material elevation 8 with `shadowColor` umber |

Scrolling shows by tone too. When content scrolls under the app bar, the bar turns linen. A fixed bottom bar ("Done for now", Start again, Next) gets a 1px Driftwood line along its top edge only while content continues beneath it. Text cut off at that edge then reads as "more below" rather than as clipped.

Every surface that carries text is **opaque**. Translucent or blurred "glass" layers (for example iOS 26 Liquid Glass) are fine in system-owned chrome but never behind instructions, labels or pictures. The scrim behind dialogs and sheets darkens the page (about 50% ink) so the foreground is unambiguous. The one allowed translucency is the golden-hour glow, which sits *behind* an opaque page color and is itself a tint of the page.

## Shapes

| Token | Radius | Applies to |
| --- | --- | --- |
| `rounded.sm` | 4px | The picture inside a mat, small inner corners |
| `rounded.md` | 8px | Chips, badges, snackbars, small wells, the print mat |
| `rounded.lg` | 16px | Picture tiles, cards, notices |
| `rounded.xl` | 28px | Bottom sheets (top corners), dialogs and call-to-action bands |
| `rounded.full` | pill | All buttons, the circular check badge, eyebrow dots |

Nesting steps down one level: a `lg` card holds an `md` mat, which holds an `sm` picture, so inner corners stay concentric. Pill buttons and rounded-rectangle tiles stay distinct: older adults should be able to tell "button" from "picture" by shape alone. Pictures are cropped to the tile shape and never letterboxed into a different shape.

## Components

Material 3 widgets are themed centrally in `gmBuildTheme`. Screens use stock `FilledButton`, `OutlinedButton`, `TextButton`, `ChoiceChip`, `SwitchListTile`, `AlertDialog` and `showModalBottomSheet`, and inherit everything from the theme. Do not restyle them per screen. The website mirrors each component as a class in `site/src/styles/components.css` with the same tokens.

**Buttons** are always a verb plus an object ("Start a gentle game", "Add photos"), with an icon *and* a label.

| Variant | App widget / web class | Height | Resting | Hover / pressed | Use |
| --- | --- | --- | --- | --- | --- |
| Hero | `FilledButton` + `minimumSize: Size.fromHeight(64)` / `.btn--primary.btn--hero` | 64 | `primary` fill, white label | `primary-deep` fill; web adds a 2px `primary-deep` ledge and a 1px press | The one main action on Home and in the website hero |
| Primary | `FilledButton` / `.btn--primary` | ≥56 | `primary` fill | `primary-deep` | The single main action on a screen or dialog |
| Secondary | `OutlinedButton` (2px Antique Gold border) / `.btn` | ≥56 | parchment fill, gold border and label | `primary-container` fill, ink label | Peer choices: "Your family photos", "Look together" |
| Tertiary | `TextButton` / `.btn--quiet` | ≥56 (≥48 in dialogs) | underlined gold label | linen fill | Exits and low-stakes options: "Done for now", "Not now" |
| Destructive | `FilledButton` with `error` colors | ≥56 | `error` fill | darker by the Material overlay | Only inside a confirmation that names the consequence |

Focus is a 3px `primary` ring, offset 3px, on every platform. Disabled buttons drop to 55% opacity and lose the gold outline, so a disabled control never says "tap me".

**Picture tile:** the heart of the product. Tap only: no drag, swipe, long-press, double-tap or multi-finger gestures.

| State | Visual | Spoken (VoiceOver/TalkBack) |
| --- | --- | --- |
| Resting, visible | Linen, 1px Driftwood border, picture inset 8px with `rounded.md` corners | "Picture name, tile 3", button |
| Hidden (optional mode) | Oat back with an inset 2px Honey frame and a 3×3 dot ornament (not "?") | "Hidden picture, tile 3". **Never announce the hidden content** |
| Selected | 4px Antique Gold border | value "Selected" |
| Matched | 4px Antique Gold border + `badge-match` (gold disc, white check, white ring), picture stays visible | value "Matched", disabled |
| Mismatch | Both stay as they are until the **next deliberate tap**. No shake, red, sound or timer | Live region: "Take your time. Tap a picture to continue." |

**Mounted print** (`print`): the picture treatment everywhere a picture is shown but not played. The picture is cropped to its frame, inset `mat` inside a Print White mat with a 1px Oat hairline and `rounded.md` corners, and decoded at the size it is shown (`GmMountedPicture`). Pack covers are 16:9 and at least 1170px wide, so they stay sharp on a large phone; topic pictures are square. The pack title is `title-lg` in Fraunces. Favorite and "Not for me" sit in a footer under a hairline, apart from the picture that starts the pack. Family photos get the same treatment on Your family photos: each is cropped to its square and mounted, never letterboxed; its state and Options sit under a hairline. Game tiles (the gentle board and picture-pack boards in the app, picture tiles on the website) have no mat: the picture fills the tile to its border, cropped to the tile's rounded shape, and the selected or matched outline is drawn over its edge so the picture never shrinks or shifts. Look together is the one place a photo is shown whole. On the website hero, prints lie on the page at slight angles with a tape strip in `accent-pale`, and settle a little on hover.

**Drawings** (the shared picture library): one set of everyday-object drawings serves the website games and the app's starter activities, so a picture looks and is named the same in both. They are drawn in code (`site/src/data/pictures.ts`, `site/src/data/picture-art/`), never generated or borrowed, on a 120 × 120 canvas with one 3px ink outline, the warm picture palette, and one light from the upper left: a translucent ink shade on the far side, a small paper-white shine, a soft contact shadow under anything that rests on something, and a faint disc of light and warm vignette behind every subject so each reads as a printed card. Subjects are things an adult knows from a lifetime (a teapot, a mantel clock, a red bus): no toys, babyish faces, blushing cheeks, speech or text, and no medical symbols. `site/scripts/export-pictures.mjs` renders them for the app as lossless WebP with the website's names in every language; `site/src/data/pictures.test.ts` fails when the app's copies fall behind.

**Comfort-level chips:** `ChoiceChip`, at least 48px tall, labelled "4 tiles", "6 tiles", "8 tiles" or "12 tiles". They have equal widths and fill full rows: all on one row when every label fits, otherwise two per row, otherwise one, so no choice sits alone. More tiles are a *choice*, never a level-up, and the app never raises difficulty automatically.

**Switch rows:** `SwitchListTile` with a plain title and a one-line subtitle that explains the consequence ("Turn off only when you prefer hidden tiles"). The whole row is the target.

**Dialogs and sheets:** a title in `headline-sm` (Fraunces), body text in `body-lg`, and at most two actions (the safe one on the right as primary). When both labels do not fit side by side, the actions stack full width with the primary first. Sheet actions span the sheet. Dialogs keep a 16px side margin, so at large text a label wraps between words, never inside one. Never auto-dismiss, never count down and never trap the user. Destructive confirmations name exactly what will be removed and say that originals in the photo library are untouched.

**Notices** (`notice`, web): a Sky fill with a Sky Line border and a 6px Sapphire left rule for information, or a linen fill with an Antique Gold rule for warm guidance. An outline icon, a bold one-line title in `body-lg`, then `body-md`. Anything the user must act on goes inline or in a dialog, not in a notice.

**Snackbars:** for non-essential, recoverable news only ("The picture library is unavailable. Your local activities still work."). Ink fill, `on-ink` text, `rounded.md`. Anything the user must act on goes inline or in a dialog.

**Status badges and progress:** an icon, a word and a color ("Ready", "Saving 2 of 5", "Needs attention"). Text is at least 16px, and progress is determinate with a percentage where known.

**Empty and error states:** say what happened, what still works and the one next action, in that order. Use a calm outline icon in Walnut. Brick is reserved for genuine failure icons.

**Ornament:** Honey (`accent`) dots, frames or illustration fills, the sunrise rule, the hero `tape` strip and the glow carry no meaning. `shadow` names the umber tint every shadow is mixed from, at 8–18%. If removing it would lose information, it is not an ornament; use `primary`.

**Website header and footer:** the header is parchment with the sunrise rule along its top and a 1px Oat hairline below; the brand name is Fraunces `title-lg`. Navigation links are Roboto `label-md` pills, linen on hover, Sunlit Gold with a 3px Antique Gold underline when current. The footer is the one ink surface: `on-ink` text, `on-ink-link` links, an `accent` rule along its top and an `on-ink-variant` hairline above the fine print.

**Tabs and navigation bars** (none ship in the app today; the picture library is bundled and opens directly): if one is added, give it an icon plus an always-visible label at ≥16px, with targets ≥48px. Show a numeric badge only when the number is useful.

## Interaction & Game Feel

The 2026 mobile-game playbook, filtered for older adults and shared play:

- **First play in one tap, within 10 seconds of launch.** Skip the splash-to-menu maze, forced tutorial, account wall and permission prompt. Teach by doing: the first board is four large visible pictures with a one-line instruction.
- **Core loop:** look, then tap one, then tap its pair, then a calm acknowledgement, then (optionally) talk about it. A session lasts about 2–5 minutes, and every screen is a natural stopping point.
- **Difficulty is player-owned.** Visible pictures and four tiles are the default. Hidden tiles and 6, 8 or 12 tiles are opt-in, and the choice persists within the session. There is no dynamic difficulty, no locked content behind performance and no "level failed".
- **Feedback timing:** a tap shows a visible state change within 100ms. Flips and cross-fades take 200–300ms with ease-out curves (`cubic-bezier(0.16, 1, 0.3, 1)` on the web, `Curves.easeOut` in the app). Hover and focus changes take 150ms. State changes persist; nothing disappears on a timer.
- **Motion clarifies, never decorates.** The only things that move are the thing just tapped (a flip, a 1px press), a card lifting 3px on hover, and the hero prints settling on hover. No parallax, no autoplay, no looping ornament, no scroll-driven animation.
- **Celebration is quiet:** "All pairs together. Play again or take a break." plus a soft optional chime. No confetti, fireworks, stars, emoji or "Congratulations!".
- **Motion:** honor Reduce Motion (`MediaQuery.disableAnimations`, `prefers-reduced-motion`) by swapping flips and transitions for instant changes. Nothing flashes more than 3 times per second.
- **Sound:** always optional and never the only carrier of information. There are no failure sounds, and the tap sound is soft.
- **Haptics:** at most a light selection tick on a match, and none on a mismatch.
- **Ethical retention:** no streaks, daily-reward calendars, energy, lives, loot, countdowns, leaderboards, ads, push-notification nagging or purchase pressure. Return visits must come from a good experience. The cues are a reminder a helper chooses to set and the hint under Today's activity on Home, both worded by the rules in `docs/retention/nudges.md` (see *Reminders* under Voice & Content).
- **Sharing:** word of mouth from one caregiver to another is the best way families find the app, so make sharing easy and ask rarely. See *Sharing* under Voice & Content.
- **Next deliberate tap, everywhere:** both the gentle board and the picture-pack game leave a mismatch face up, and a hint's pair visible, until the player taps again. That tap turns them over and starts the next turn. No game state changes on a timer. Exception: the Moments redesign below turns a mismatched pair back after one second (see Moments › Motion).
- **One paced exception:** the website's calm breathing pause (`site/src/games/CalmBreathing.tsx`) changes its circle on a timer, because pacing is the activity. It starts only on a tap, stops on a tap or by itself after six breaths, announces only starting and stopping, and honors Reduce Motion. Its circle is the one place the full gold ramp appears at once (`accent-pale` → `primary-container` → `accent-deep`, with a 3px `primary` edge). No game uses this pattern.
- **Optional prompts** in Look Together are open-ended ("What do you notice in this picture?"). They are never "Who is this?" or "Do you remember…?".

## Voice & Content

Write plain, warm, adult English at about a US grade-6 reading level. Use short sentences, verbs on buttons and no jargon. The voice matches the type: a headline may be warm and a little literary ("Gentle games and activities for people with dementia"); the sentence under it is plain and practical.

| Do | Don't |
| --- | --- |
| "Start a gentle game" | "Play now!!" / "Train your brain" |
| "Take your time. Tap a picture to continue." | "Wrong! Try again" |
| "All pairs together. Play again or take a break." | "🎉 Congratulations! 12 moves in 0:43" |
| "Done for now" | "Quit game" / "Give up" |
| "What do you notice in this picture?" | "Who is this? Do you remember?" |
| "Copies stay on this device." | "Secure cloud AI sync" |

### Sharing

Make sharing easy to find and rare to be asked about. Share from a warm moment, never from a gate.

- **Always available, never pushed:** a quiet "Share with family" text button sits at the bottom of Home (`ShareWithFamilyButton`).
- **Suggested rarely, inline:** after a finished game, `ShareInvitation` can appear *inside* the end-of-game message, never as a separate pop-up. It reads "Enjoying these pictures together? Another family might enjoy them too." with one "Share with family" button.
- **When (`SharePolicy`):** first after the 3rd finished game, then at most once every 30 days. It stops for good after one share or after being passed by twice. Carrying on (Play again, Done for now, another pack) is a complete answer; there is no "Not now" decision to make.
- **Never:** during play, at launch, by notification, with a countdown, as a condition for continuing ("share to continue"), or in exchange for rewards or unlocks. Don't say "challenge" or "invite friends to compete".
- **The message** is plain and personal and carries the right store link for the device: Google Play on Android, the App Store listing (`appStoreUrl`) on Apple devices. No tracking parameters.
- **Privacy:** the counters live only on this device (`shared_preferences`). Nothing from the counters is sent anywhere until the person chooses a share target; the anonymous usage statistics never include them.

### Ratings

Ratings let other families judge the app before installing it. Ask the platform, at a pause, the same way for everyone (maintainer decision, 2026-10-30).

- **Prompt (`ReviewPolicy`):** only Apple's own rating prompt, requested when Home is shown again after a finished game, from the 4th finished game on a 2nd day of play, at most once every 120 days. The system decides whether it appears and caps it at three a year.
- **Link:** Help and privacy has one optional "Rate Golden Moments" button under *Tell other families*. It opens the store only after a tap.
- **Never:** a custom rating dialog (Apple forbids it), during play, at launch, on the finish message, together with the share suggestion, with an incentive, or after a "Do you enjoy it?" pre-screen that sends only happy people to the store. Support stays separate from rating.

### Reminders

An optional cue a helper sets, not a hook (GM-038, approved 2026-10-30). Varied wording approved 2026-11-28; the lines and the rules for picking one are in `docs/retention/nudges.md`.

- **Off until chosen:** "Gentle reminder" on Home opens a page with days, a time and one "Turn on reminder" button. The notification permission question appears only after that tap, never at launch.
- **Wording:** each note names the day's activity and, where it can, the day's pictures; the body comes from a fixed set of lines picked on the device, never repeated within 21 days. A question in a note is one for two people to ask each other about what they like, never what they recall. Never count days, mention a missed day, use exclamation marks or urgency, or say what the activity does for anyone. Every line must read kindly to both the helper and the person on a lock screen anyone can see.
- **Control:** "Turn off reminder" is always on the same page. Changing days or time reschedules at once. At least one day stays chosen.
- **Platform:** iOS only until Android is built and tested; elsewhere the entry is hidden, not disabled.

Never use: brain age, score, IQ, train, sharpen, decline, therapy, treatment, prevent, clinically proven, "for patients" or medical symbols. Mentioning dementia or Alzheimer's describes the audience, not an outcome.

## Accessibility

Acceptance for any screen change. "Implemented" is not "verified"; record device checks in `docs/specs/release-status.json` only when they were actually performed.

- **Targets:** ≥48×48 for every control, ≥56 high for buttons, 64 for the Home hero action and tiles ≥64 (as large as the screen allows). Interactive elements are at least 8px apart.
- **Contrast:** text ≥4.5:1, with body text aimed at ≥7:1. Control boundaries and selection indicators are ≥3:1. Re-measure when a color token changes; the figures in the Colors tables are the record.
- **Text scale:** check 100%, 150% and 200%, portrait and landscape, on iPhone SE, iPhone Pro Max and iPad. Nothing essential clips or truncates. Fraunces is wider than Roboto, so re-check every headline that sits beside an icon or an action at 200%.
- **Screen readers:** every tile is a button with a position and state. Hidden tiles use generic labels and never leak their picture. Visible family-photo tiles may include the user's saved caption and description in their semantic label (legacy board only; the Moments board says "Family photo 2", see Picture pairs boards); those labels are user-entered, not automatically generated. Live regions announce turn guidance. Decorative icons, prints, glows and rules are excluded.
- **Motion and sound:** the app and the website are fully usable with Reduce Motion on and the sound off.
- **Focus:** keyboard and switch-access focus is visible (a 3px `primary` ring, ≥3:1) and follows the reading order.
- **Store labels:** declare an App Store *Accessibility Nutrition Label* feature (VoiceOver, Larger Text, Sufficient Contrast, Reduced Motion, Differentiate Without Color) only after it has passed on a real device for the submitted build.

**Store design:** real UI dominates every screenshot, with one message per frame. Use consented or licensed demonstration pictures, never sensitive user content. No medical symbols, clinical badges, scores or invented reviews. Frame captions are Fraunces on parchment, over a single glow at most. See `docs/specs/screenshots.md` for sequence and release gates.

## Do's and Don'ts

- **Do** start the first activity in one tap with four visible pictures and no setup.
- **Do** use `Theme.of(context)` roles, `gm…` tokens and `--gm-*` custom properties. Add a token here before adding a new color, size or font in code.
- **Do** mount every picture on a Print White mat inside its linen card, and keep corners concentric (16 → 8 → 4).
- **Do** set headlines in Fraunces and everything that is read in Roboto, with generous space between them.
- **Do** pair every icon with a word and every color with a shape, icon or word.
- **Do** let content scroll and reflow at 200% text, in landscape and on iPad.
- **Do** keep "Done for now" or Back visible on every screen, and confirm before deleting copies.
- **Do** honor Reduce Motion and keep sound optional.
- **Don't** add clocks, move counters, scores, streaks, confetti, countdowns or auto-dismissing dialogs, anywhere in the app or on the website.
- **Don't** use bright gold (`accent`, `accent-pale`, `accent-deep`) for text or as the only outline, or color difficulty as green, orange or red.
- **Don't** set text below 16px, Fraunces below 24px, ALL CAPS, tightened tracking in body text, or a text scale clamped anywhere but the app-wide 100–200% range.
- **Don't** add a third typeface, a grey shadow, a second glow, a gradient behind body text or a dark mode.
- **Don't** auto-advance turns, auto-hide mismatches (except the Moments one-second turn back and face-down preview), or raise difficulty automatically.
- **Don't** use translucent backgrounds behind text, or pure white pages.
- **Don't** imply diagnosis, treatment, cognitive measurement or clinical validation in UI, copy or store art.

## Moments redesign (GM\_REDESIGN)

> Status: foundation tokens and theme builder only. No screens are changed.
> Enable with `--dart-define=GM_REDESIGN=true`. Default build is unchanged.
> Legacy tokens above remain active until this flag becomes the default.

The Moments redesign replaces the Golden Hour palette with a two-area system:
**player** (dark forest-green surfaces, gold actions) and **carer** (warm parchment
surfaces, forest-green actions). Both areas share the same accessibility principles as
the legacy design. Carer DARK mode is deferred.

### Fonts

| Family | Role | File | Licence |
| --- | --- | --- | --- |
| **Atkinson Hyperlegible Next** v2.001 (variable) | All UI text: body, labels, buttons, chips, titles | `assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf` | OFL 1.1 |
| **Charis SIL** Bold | Scene titles and `displayLarge` only | `assets/fonts/Charis-Bold.ttf` | OFL 1.1 |

Roboto and Fraunces remain bundled for the legacy default build.

### Type roles

| Role | iPhone size | iPad size | Weight | Family | Dynamic Type cap |
| --- | --- | --- | --- | --- | --- |
| `moments-display` | 40 / 1.08 | 48 / 1.08 | 700 | Charis SIL | 47 |
| `moments-title` | 28 / 1.15 | 34 / 1.15 | 700 | Atkinson | 34 |
| `moments-lead` | 24 / 1.3 | 28 / 1.3 | 400 | Atkinson | 43 |
| `moments-button` | 22 / 1.0 | 24 / 1.0 | 700 | Atkinson | 29 |
| `moments-label` | 19 / 1.2 | 21 / 1.2 | 700 | Atkinson | 26 |
| `moments-body` | 19 / 1.35 | 20 / 1.35 | 400 | Atkinson | 59 |
| `moments-small` | 17 / 1.2 | 17 / 1.2 | 700 | Atkinson | 23 |

**Text floor is 17 px** (`moments-small`). `moments-body` may scale freely to its
cap (59 pt) to aid legibility; titles and buttons are capped so controls stay
on-screen at 200%. Caps are `gmMCap*` constants; apply by clamping
`MediaQuery.textScaler` per role at the widget level.

**Picture names.** A name on a card in the list of pictures is never broken inside a
word: it is drawn smaller, down to the text floor (`gmMTextFloor`), until its longest
word fits. A theme with a name that does not fit even then shows one card fewer in a
row (one on a phone, two on an iPad).

**Carer area.** Every role (titles, group labels, the back link, row text)
scales as far as body text does (`gmMCarerTextScaleMax` = 59 / 19, about 3.1×),
so a page title is never smaller than the rows under it. Where one word would
not fit the line, the text stops at the size where it does, so a word is never
split in the middle. From a text scale of 1.3 (`gmMCarerStackedScale`) a row
puts its value on its own line under the title, with the chevron at the end.

### Controls

- All interactive controls: ≥48×48 (same as legacy).
- All buttons: ≥**56 tall**. This overrules any hifi measurement showing 48 for carer.
- Player primary button: ≥**64 tall** (120×64 minimum size in `FilledButton`).
- One filled button per screen. Keep the way out always visible.
- Anything that takes a touch takes it on at least 56 × 56, also where it is drawn
  smaller: the heart on a picture card is drawn 44 (`moments-heart`).
- The last button of a player screen ends at least 20 above the Home bar
  (`moments-home-bar-room` from the bottom of the screen; `momentsBottomInset`).

### Button rows

Approved with the button review (product owner Tuấn, 2026-12-24).

- One gold button per screen, and at most two outlined ones, in one row
  (`MomentsButtonRow`). A row never turns into a stack, in any language or text size.
- A button that does something has an icon and a short label. Cancel and Not now
  have no icon. In the carer area whatever removes something is brick-outlined with
  the bin (`MomentsCarerButton.danger`).
- The icon sits beside the label (after it for a forward arrow). When a label of the
  row does not fit, every button of the row puts its icon above its label; the longest
  word is then drawn smaller, down to the text floor, before it would break. Button
  labels grow to at most 140 % (`gmMCapButton`).
- Two outlined buttons are equally wide while both fit. Continue and Restart on Home
  share a row, each as wide as its words need.
- Previous is round with only its arrow; Next takes the rest of the row
  (`MomentsStepButtons`). Look closer and Close are round too. An icon-only button
  always has a spoken name.
- The way out says where it goes (`MomentsExitButton`): Home, All pictures, Themes,
  Carer area. It stands at the top start and has no arrow, so a screen never shows two
  arrows pointing the same way.
- On a board Take a break and the round share one row (`MomentsPlayBar`): dots and
  "1 of 3", without a frame. Where it is narrow the dots go above the words, then the
  pause icon above its label.
- A touch changes colour, icon or words, never size or place: a button with two labels
  (Hide and Show) keeps the room of the longer one.

### Picture pairs boards

Approved with the boards review (product owner Tuấn, 2026-12-24; the largest counts
await Hồng's confirmation and are set in one place, `support_level.dart`).

- **Two choices, no levels.** How the pictures start (Face up, Face down) and how many
  there are (4, 6, 8, 12, 16; 24 on an iPad only). Every count works both ways. 4 face up
  is the default. A count the device or the picture set cannot give plays as the next
  smaller one; the saved choice is not changed.
- **Columns × rows.** Every row is full.

  | Pictures | iPhone | iPhone SE | iPad upright | iPad on its side |
  |---|---|---|---|---|
  | 4 | 2×2 | 2×2 | 2×2 | 2×2 |
  | 6 | 2×3, names | 3×2, names | 2×3 | 3×2 |
  | 8 | 2×4 | 2×4 | 2×4 | 4×2 |
  | 12 | 3×4 | 3×4 | 3×4 | 4×3 |
  | 16 | 4×4 | 4×4 | 4×4 | 4×4 |
  | 24 | – | – | 4×6 | 6×4 |

  On an iPhone SE six pictures go back to two columns when a word of a name would break.
  A phone on its side has two rows.
- **Tiles are square and as large as the room allows**, at least `moments-board-tile-min`.
  The picture is inset `moments-board-tile-inset`. The gap is `moments-tile-gap`, or
  `moments-board-gap-dense` between four columns on a phone. Tiles below 100 pt have the
  small radius. The whole board is on screen at every text size.
- **Names** are written only on the six-picture phone board, under a picture that stays
  square. Every tile speaks its name.
- **A picked tile** has the white frame and, inside it, a thin dark green line, so it
  shows against a pale picture too. A state changes colour or icon only, never a tile's
  size or place.
- **The conversation idea** is under the board. It starts open on an iPad, and on a phone
  with 4 or 16 pictures; otherwise it starts folded. On an iPad on its side the instruction
  and the idea are a `moments-idea-column` column right of the board, centred on it. The
  column keeps the room of the open idea, so nothing moves when it folds.
- **Pictures.** A board shows single things, never a whole painted scene. No picture comes
  twice, and things easily taken for one another (teapot and kettle) are kept apart while
  the set has others (`board_pictures.dart`). One board has one style: the painted tiles of
  one theme, the simple drawings of one theme, the photo-style pictures of one theme, the
  old-days pictures of one theme and one region, or family photos.
- **Photo-style**: 84 pictures in five themes (Animals, Cars and travel, Food, Flowers,
  Places), generated with an AI image tool (`docs/photo-style-image-sources.json`). They look
  like photographs and are not: never call them real photos. A car is named by its colour or
  kind, never by a make (product owner Tuấn, 2026-12-24).
- **The old days**: 64 pictures of things from some decades ago, generated with an AI image
  tool (`docs/old-days-image-sources.json`). They look like old photographs and are not: never
  call them real photos. Four themes of its own (Home, Cars and travel, Streets, Music), each
  with eight pictures from Europe and eight from Asia. A board has pictures of one region only
  and at most 16 tiles; a larger chosen size stays saved. The conversation ideas are open and
  about today or the picture, never "Do you remember" (product owner Tuấn, 2026-12-26).
- **Family photos** are a card of the theme chooser when at least two photos are shown and
  they are not turned off in Picture styles; a hidden photo is never used. The board is the largest size up to
  the chosen one that the photos can fill, and the chosen size stays saved. It never tests
  who anybody is: no caption or description on the board, beside a large photo, on the end screen or for a screen
  reader, at any size. A tile speaks "Family photo 2, tile 5". A photo fills its square
  tile; an upright one is cropped around a point a little above its middle
  (`gmMPhotoTileAlignY`, -0.5), where faces mostly are. A photo that cannot be read any
  more is taken off an untouched board; once play has begun its pair is set aside as found,
  so the round can always end. The photo between the rounds and at the end is whole, in a
  frame of its own shape. Photos are only read (product owner Tuấn, 2026-12-24).

### Choosing a theme

Product owner Tuấn, 2026-12-25. Picture pairs and Look together share one chooser
(`MomentsChooserView`).

- **Four cards at a time**, two to a row (four on an iPad on its side), nothing to scroll at
  100 % text. A small phone first gives up room around the name, then picture height, from
  `moments-theme-picture-target` down to `moments-theme-picture-min`. Where it is still tight
  a name that would need two lines is set a little smaller on one. On a phone less than 700
  high "Choose a theme" is not drawn above the style row; a screen reader still reads it.
- **The style row** (Picture pairs, `MomentsSegmentRow`; product owner Tuấn, 2026-12-26)
  stands between the heading and the cards: Photo, Simple, Painted, Old days, always in this
  order, only the styles that are on, and no row when one is on. A tap swaps the cards in
  place and is saved as the style shown first, so Start follows. Selection changes colour
  only: nothing moves or grows. Each cell is a button of a group that reads out selected, at
  least 56 high. Cells are equal while every word has 12 on each
  side in its pill; otherwise they follow the words, with the same room beside each, whichever
  is chosen. From 130 %
  text, or when the words do not fit, there are two cells to a row and the page scrolls.
- **The order never changes** between visits: Animals, Cars and travel, Food, Family photos,
  Music, Flowers, Places, Home life, Work and trades. The person's interests come first. A
  theme with nothing to show leaves its place to the next. In Picture pairs the cards are the
  themes of the selected style; The old days has its own four and no More themes. In Look together Family photos stand
  first.
- **More themes** swaps the cards in place and reads First themes on the last ones. Cards,
  button and Play again stay where they are, also when the last group has fewer cards.
- **Play again** (Picture pairs) appears between the cards and More themes once a board was
  played: always the last game in the style it was played in, whichever style is selected.
  Until then More themes stands right under the cards. When the style is off or has no pictures the next one is used; when
  the theme has none left the card is not shown.
- **A tap on a theme starts it** in the selected style. One
  game has one style. Painted opens a painted scene of the theme with its three rounds, never
  a hidden one, and another scene the next time.
- **Three rounds in every style** (`MomentsPictureRoundsPage`; product owner Tuấn, 2026-12-26).
  Photo-style, Simple, The old days and family photos play as a painted scene does, on the same
  screens: a board, then one of its pictures large with its name, a conversation idea and Next
  round; a board of other pictures and one of those; then one picture as large as it fits, with
  no name, and Done. Pictures are whole, never cropped. A family photo has no name in any round.
  - Pictures not yet shown in the game come first, before those also the ones the game before
    did not have. One comes back only when the theme has too few: the board is never made
    smaller to avoid it. The last picture is not one already shown large while there is another.
  - The old days keeps one region through all three rounds.
  - The break shows a picture of the game, whole in its frame: one of the board, the same for
    the whole round and also the one shown after it. The theme's painted scene stands there only
    when no picture can be opened.
  - Take a break works in every step. Opened again, a game starts at round 1; a board left
    unfinished comes back in its own round without a question, as in a painted scene. A board
    saved by an earlier version is round 1.
  - The last game is saved with the first finished board, and History gets one day at the end,
    not one for each round.
- **The end of a game** has Play again (gold), then Themes and Pictures in one row. Pictures
  opens "Which pictures?": the styles that are on and have pictures for this theme, "Just
  played" on the current one. It changes this game, not the carer's setting. With one style,
  for family photos and for The old days (its themes belong to no other style), there is no
  Pictures button and Themes fills the row.
- **Look together** of a theme shows up to twelve pictures from the styles that are on.
  The old days is one card there; when it is the only style, its four themes are the cards.
- **Painted scenes**, the last card of Picture pairs in the Painted style and of Look
  together while Painted is on, lists every painted scene
  with the favorites first, so that single scenes and favorites stay in reach.

### Picture styles

Product owner Tuấn, 2026-12-25; The old days added 2026-12-26. Four styles: Photo-style,
Simple, Painted, The old days, in that order until somebody chooses. Kept on the device only (`moments_picture_styles_v1`) and never sent.

- **First run**, step 3 of 4: "Which pictures do they like?" with the first three styles; The
  old days is found in the style row and the carer area. Several may be chosen; those
  come first and nothing is turned off. Not sure yet clears the others; Not sure yet, nothing
  or Skip leave the usual order and count as no choice. Steps 2 and 3 have Back. Who finished the first run before
  does not see it again.
- **Carer area › Picture styles**: a switch for each style, Show first among the ones that are
  on, Family photos and, while The old days is on, which places to show. The last style that
  is on is locked. Turning a style off deletes nothing.
- **Places of The old days**: A mix of both (default), Asia or Europe. One game is one region;
  a mix takes the other region for the next game. An unfinished board keeps its own.
- Settings of an earlier version load unchanged, with The old days on and last.
- **Start follows the choice** (product owner Tuấn, 2026-12-26). Once a style other than
  Painted was chosen to come first (first run, style row or Show first), Start and Start playing open Picture
  pairs of a theme that has that style, the person's interests first; Today's pictures and the
  reminder use single pictures of it. With Painted chosen, or nothing chosen, Start is the
  painted session. A choice is saved as one, because choosing only Photo-style gives the usual
  order. An unfinished painted session keeps Continue and Restart on Home.
- **A style that is off is in no activity.** With Painted off, Start on Home opens a theme (the
  person's interests first) instead of a painted session, Today's pictures and the reminder use
  single pictures, and an unfinished painted session is kept but not offered until Painted is
  on again.

### Carer parts

- **Notice** (`MomentsNotice`): `moments-fb-info` pair, radius `moments-thumb`,
  inset 16. A finished action leads with the done icon, a problem with the alert
  icon, 8 before the words and level with their first line; a notice that is only
  read has no icon. The fill is the same for all three. Its actions sit inside,
  main one first.
- **Question** (`momentsAsk`): Cancel is the filled button and comes first; the
  action that removes something is the brick-outlined button with the bin below it. At large
  text the words scroll, their lower edge fading until the end is reached, and
  both buttons stay put. It never closes by itself.
- **Direction**: arrows and chevrons point the other way in a right-to-left
  language; no other icon is mirrored.
- **Switch row**: the whole row is the target. Off is a white track with an
  outline and a grey knob; locked is the same switch at `gmMDimmedOpacity`.
- **Picture card** (library, family photos): nothing lies on the picture. The
  name row holds the heart, or the word Hidden with its icon. A change of state
  changes colour and icon only, never the card's size.
- **List and page** (iPad, from `moments-split-min`): every carer page opens
  beside the list. Its row has the selected fill and a `moments-carer-current-bar`
  bar in the action green at the start edge; its words are not bolder. The list
  scrolls by itself only to keep that row in sight. A page opened from the open
  page has its back link; the first one has none. An activity covers the whole
  screen, ends with Done and returns to the page it was opened from.
- **Text field**: bold label above, help below, radius `moments-field`; the
  outline goes from 1 to 2 in the action green when focused.

### Colors: rules

- **Player gold** (`gmMPlayerActionPrimary` `#FFD86C`) is used only as a fill,
  badge disc and focus ring. Never as text color. Never as the only outline.
- **Color is never the only signal**: pair every state change with a border, icon or word.
- Bright gold `#FFD86C` measures below 3:1 on dark green; it is decorative as text.
- Body text ≥7:1, all text ≥4.5:1, outlines ≥3:1 — same WCAG AA/AAA targets.
- High-contrast overrides: pass `highContrast: true` to `gmBuildMomentsTheme`.
  HC values are the `-hc` YAML tokens and `gmM*Hc` Dart constants.

### Motion

- Feedback: 150 ms, `Cubic(0.2, 0, 0, 1)` (`gmMDurationFeedback`, `gmMCurve`).
- Transition: 200 ms, same curve (`gmMDurationTransition`).
- Reduced motion: 0 ms, fades only. No translate/scale/flip/rotate.
- Nothing animates on a timer or loop, except the three loading dots (below) and the light sweep of a foil scene card in the scene list (Pictures with sound and movement).
- Exception, living pictures (product owner Tuấn, 2026-12-13): a scene with sound and movement (so far Rocky bay) shows its whole-scene step as a living picture. Its layers drift slowly in depth, plants sway, the sea and shore move, clouds pass, and now and then a dolphin jumps (randomly every 30–50 s). Since 2026-12-14 a scene may also show soft steam from a funnel or engine, slow dust in a sunbeam (motes fade in and out over about 10 s and only shimmer gently, far below 3 flashes a second), or a small flock that crosses the far sky now and then (every 30–55 s, about 8 s across). Quiet music loops at −24 LUFS and the sea at −28 LUFS. Nothing in it changes the game state, asks for a tap or counts anything. With Reduce Motion the picture stays still; sound pauses when the app leaves the screen.
- No confetti, streaks, countdowns, stars.
- Player screens (Home → scene list → play, Today) fade in over 200 ms (`MomentsPlayerRoute`); the page below never moves. The iOS edge swipe still goes back, following the finger. Carer pages keep the standard iOS push.
- Steps inside a session (round → picture moment → round → end) fade through: the old step goes at once, the next fades in over 200 ms (`MomentsFadeThrough`).
- A held button or tile sinks onto its 4 pt ledge (150 ms) and rises when let go; a quick tap still sinks fully. With Reduce Motion only the colour changes.
- A face-down tile turns over in place (a 200 ms flip on the vertical axis): it never moves or resizes. Its back fills the whole tile, as in hi-fi 49: a `moments-player-card-back` panel on the raised green with a hairline diamond lattice, and the Golden Moments mark in gold inside a gold ring (at most 76 pt). A found pair dims over 200 ms and its tick fades in, growing from 0.8 to 1 with no overshoot.
- A mismatched pair stays in view for one second (`gmMDurationMismatchPause`), then turns back on its own: face-down tiles flip back, face-up tiles return to their resting colour over 150 ms, and "Have another look." cross-fades back to the board title. A tap before then turns it back at once. No sound, shake or red (Tuấn, 2026-12-13, so the rule of the game shows itself).
- Pictures that start face down: a new board first shows every picture face up under "Have a look first." for 2 s, whatever the number of tiles (`gmMDurationPreview`; a glimpse of how the game goes, not time to memorise), then all tiles turn over together with the 200 ms flip and the title cross-fades to "Find the two that match". Tiles cannot be picked during the look; no countdown, bar or number is shown. A board taken up again after a break or a restart of the app goes straight on, face down. Nothing else changes on a timer (product owner Tuấn, 2026-12-13: older players should not need to do anything to start).
- The conversation idea box grows and shrinks over 200 ms when opened or folded; a new idea cross-fades in over 150 ms.
- Haptics (redesign): a selection tick on a pick, a light impact on a match, nothing on a mismatch.

### Pictures with sound and movement

A scene that has its own sound and movement is marked in play by one thing
only: a 3 pt rainbow foil (`moments-foil-*`, the same family as the full set
cards of board 54), never a word or a badge. The full set scenes get it
(`MomentsScene.soundAndMovement`, by tier; Tuấn, 2026-12-13: shown ahead of
the sound and movement itself, which must land before release), on every
screen of their play: the board, the picture moment, the break and the
ends. In play the foil never
moves; it keeps clear of the rounded screen corners, the status bar and the home
indicator, and stays under Reduce Motion (boards 54c, 54d):

- Scene list: in each theme the free scenes, then the ad ones, as usual
  cards; the two full set scenes follow as wide foil cards (frame C7), one to
  a row on a phone, two on an iPad: the picture, with no wash of its own,
  under a 6 pt pastel rainbow rim and three still sparkles, with the name
  (Charis 28) and one line on what moves and sounds at the bottom. Above 130 %
  text the green shade stands behind all the words, however high they climb. A light
  passes over each foil card as on a holographic trading card, crossing from
  the top start corner to the bottom end one in 2.4 s (ease in-out), then
  6 s at rest (`gmMDurationFoilSweep`, `gmMDurationFoilRest`). As on a
  card where only parts of the art are printed in foil, the light shows only
  on the picture's bright parts (petals, stones, water, light on leaves:
  brightness from `gmMFoilHoloFrom` 45 % over a `gmMFoilHoloRamp` 20 % soft
  edge); dark grass and shade stay as they are. There it is a rainbow with a
  thin bright core (`moments-foil-wash-*`, `gmMFoilSweepOpacity` 25 %, added
  as light). The band is a third of the card's diagonal wide
  (`gmMFoilSweepWidth`). On the rim (`gmMFoilSweepRimOpacity` 80 %) it turns the foil
  vivid rainbow where it passes, and the rim's colours flow one full turn
  along the card during the pass, so the rim rests as it started. Cards start at different
  points so they never shine together; it is decoration, carries no meaning
  and needs no tap. With Reduce Motion the light never passes. The only
  looping ornament in the redesign outside loading (product owner Tuấn,
  2026-12-13); it never runs in play.
  No lock, price, "full set" word, Preview or "Ready to play": every
  scene is open (Tuấn, 2026-12-13).
- Face down: each card back gets a 3 pt inner foil edge and a soft
  diagonal sheen (`moments-foil-sheen` → mint → cream, 20 %) under the emblem,
  all inside the card.
- Face up: the pairs sheet gets a 3 pt foil frame 8 pt inside its top
  and sides (radius 40), full colour to 30 % of its height, fading out by 82 %.
- Picture moment, iPhone: a 3 pt inner foil edge on the picture, clear in its
  top 30 %, growing to full colour by 78 % and along the bottom curve.
  iPad upright: a 3 pt foil edge on the floating sheet. iPad on its side: a
  3 pt foil line on the green side of the seam, fading out at both ends.

### Home picture and scene shades

- Home shows the first corner picture of the painted scene Start will play, picked ahead
  from the person's interests; with an unfinished session, the first corner of
  that session's scene. Start then opens on exactly that scene (product owner
  Tuấn, 2026-12-14). Before any scene is chosen, the garden scene shows.
- While Start opens a theme (Picture styles), Home shows a picture of exactly that theme in
  exactly the style it opens in, for The old days also in that region (product owner Tuấn,
  2026-12-26). The theme is picked ahead (`MomentsStartTheme`) and stays until it was played or
  the style, the places or the interests change, not on every visit. A theme without pictures in
  the first style shows its picture of the style it does open in. Never a family photo.
- These 21 pictures are 2:3, their subject 26 to 62 % down, the top quarter empty
  (`docs/home-image-sources.json`). They are pale at the top, so they have the shade of a
  picture above content (`MomentsTopShade`) under Home's own: white on the status bar keeps
  4.5:1. The painted scenes keep Home's shade alone.
- Another picture is decoded first, then fades in once over the one before (150/200 ms,
  instantly with Reduce Motion). The sheet, the chip and the buttons do not move, and turning an
  iPad does not fade it again. The loading and launch screens keep the garden.
- On an iPhone the Home picture is as wide as the screen and shown whole at the
  top (402 × 603), never cropped at the sides; the loading and iOS launch screens
  show it the same way, so nothing moves between them (`MomentsHomePicture`,
  product owner Tuấn, 2026-12-22). A screen no taller than the picture (iPad) is
  covered from the top.
- Home: a scene-fade shade under the status bar and the chip, then the picture
  melts into the scene fade colour. iPhone, measured on the picture: 60 % at the
  top, 20 % at 11.6 %, clear from 23.2 % to 60 %, 55 % at 80 %, solid exactly at
  its bottom edge. iPad, measured on the screen: 60 %, 20 % at 8 %, clear from
  16 % to 50 %, 55 % at 68 %, solid by 84 %.
- Home's activities: Picture pairs and Look together, two equal tiles on every
  device, content at the top. From 150 % text, or when a word would break, they
  stand one above the other (product owner Tuấn, 2026-12-25).
- A scene picture above content (break, picture moment, Look together): a
  scene-fade shade, 60 % under the whole status bar, gone 44 pt below it
  (`gmMPictureShadeFade`, product owner Tuấn, 2026-12-22).
  Under the status bar the picture is blurred, strongest at the top edge
  (`gmMSceneBlurSigma` 12) and easing to sharp just below the status bar (1.2 ×
  its height, `gmMSceneBlurReach`), in eight steps (`MomentsTopBlur`). Home blurs
  the same band. This is the one
  blur over a picture (product owner Tuấn, 2026-12-14): it only softens the
  picture under the status bar, and nothing that carries text is blurred.

### Look together

The Daily moment is part of Look together since 2026-12-25 (product owner Tuấn).

**Choose pictures.** The way out with "Look together" beside it (under it where a
word would not fit), then one gold card, "Today's pictures" / "New every day", with
the first picture of the day (`MomentsTodayTile`); one tap opens the day's three.
The themes follow, four at a time (Choosing a theme).

**One screen for pictures** (`MomentsPictureView`), for Today's pictures and for a
scene: "Today's pictures · 1 of 3" or "Flowers · 1 of 3", the name, one
conversation idea of the picture's own theme, and Previous and Next
(`MomentsStepButtons`): both are always there, Previous dimmed on the first picture,
Finish on the last; the row is equally tall on every picture. On an iPad on its side
the buttons stay at one height and longer text grows upwards. Themes stands at the
picture's top start and the round Look closer at its top end; Look closer has no Hide
for a painted picture. A scene shows its two corners, each named by its three things,
then the whole scene, which moves and sounds where it can.

**The end** has Look again (gold), then Themes and Home in one row; opened from the
carer area Done takes the place of Home and returns to the page it came from.

**Today's pictures**: the first corner of three scenes (three single pictures while
Start opens a theme, see Picture styles) chosen by the date, never a
hidden scene, and not the scene of an unfinished Today session. The same day shows
the same three. Leaving at any picture saves nothing; Finish records the day in
History and shows "A lovely moment together." with whether it was saved. Finishing
leaves no mark on Home (product owner Tuấn, 2026-12-22). Every reminder is named
Today's pictures and opens them directly, with Home as the way out. History calls
days saved before the change "Daily moment", later ones "Today's pictures".

### Picture library

In the carer area: Favorites and Hidden with how many each has, then the eight
themes. Cards stand two to a row, three from 560 of room, one from 130 % text;
the cards of a row are equally tall (`MomentsEqualRow`). On a theme the heart marks
a favorite and a tap on the card opens the picture's two switches, Favorite and
Show in activities. A hidden picture's favorite switch is locked but remembered.
At least four pictures always stay in the activities. A favorite taken off on the
Favorites page keeps its place until the page is left. Favorites stand first in
the player's list and in their own theme too (product owner Tuấn, 2026-12-22).
Saved choices that cannot be read are never written over: everything shows, the
switches are off, and "Clear these choices" asks first. A choice the device does not
take holds until the app is closed, and the page says so.

### Family photos

**Carer area.** "Your family photos" holds one button (Choose photos), how many of
the 24 there are, and the photos as the same cards as the library, in the order they
were added. While photos are copied the button waits and a notice shows how far it
is; a full collection says how to make room instead of showing the button. "Photo
options" has no Save: a caption, a description for screen readers, Favorite and Show
in activities are kept as they change, each on its own, so details that cannot be
read are never written over. A change that was not saved stays on the page with "Try
again". A list that cannot be read, or that a newer version wrote, says so and is
never shown as an empty collection.

**Looking together.** "Family photos" is the first theme card of Look together,
only when a photo can be shown and they are not turned off in Picture styles; favorites come first and hidden ones are left out. A photo is
always shown whole (`BoxFit.contain`) on the darkest green, with nothing drawn over
it: All pictures and the round Look closer stand above it, and it keeps at least
224 of height. The caption is the title; without one there is none. On a short
screen and from 130 % text the conversation idea starts folded. Hide this picture,
inside Look closer, returns to the photos, moves on to the next photo and says where to bring it back, with Undo; it asks
nothing. Look closer, or a touch on the photo, opens it alone on the whole screen
without the status bar, whole at first; "Make bigger" fills the screen, a touch
enlarges around that spot, and a finger moves it, never past the photo's edges.
Finish on the last photo records the day in History (product owner Tuấn, 2026-12-23).

### Help for you

A third group in the carer area (product owner Tuấn, 2026-12-22): What is hardest
today?, Plan my day and Healthy habits. All three are something to read; nothing is
scored, ticked off or counted.

**What is hardest today?** Eight moments, then Your notes, with a number only when
there are notes. A moment shows three numbered tries, when to get help in a notice
without an icon, one activity by its Home name (none for "I'm worn out"), and how it
went. Tapping an outcome saves at once. One visit to the page is one note: another
outcome, or words written later, change that note. An activity opened here returns
here with the words still in the field.

**Your notes.** By day, newest first. "Remove" is red text beside the note, under it
from 130 % text, and always asks. Notes that cannot be read are never written over:
the page says so, offers Try again and, last, Clear all notes, and the moment pages
lock their field and outcomes while the tries stay usable. While notes are read the
page is silent; it never says "nothing yet" too early.

**Plan my day** starts at the part of the day the greeting on Home names, for someone
cared for. Look together is one row, also where the plan suggests the Daily moment.
Suggestions are dots with text; only activities have a chevron. "Me" has none.
**Healthy habits** opens with what is not proven and never promises.

### Language

Search, then the device's language with the name it resolves to, and the chosen one
when that is another. Below stands every language by its own name in the order of
those names, with what it is called in the language of the app under it (English
where the system has no name). Either name finds it, without accents. Nothing found
is said in a notice, never as an empty page (product owner Tuấn, 2026-12-22).

### Loading screen

The app opens offline in about a second, so loading is one calm screen: the Home
scene (same image, fit and alignment as Home, so nothing jumps), fading into
green at the bottom, and one column docked bottom centre: the mark, "Golden
Moments" (`moments-display`, 48 on iPad), "Getting today ready" (`moments-body`,
20 on iPad, secondary text colour) and three dots. Mark and bottom gap per form
factor: 104 / 88 (iPhone), 136 / 120 (iPad portrait), 120 / 120 (iPad landscape, as portrait, so the mark does not jump after the launch screen; Tuấn, 2026-12-22).
The dots are paper coloured, 8 px, and their opacity (1 / .55 / .25) rotates on a
1.6 s ease-in-out loop; with Reduce Motion they stay still. No spinner, no
percentage, no countdown, no artificial delay. When Home is ready its sheet slides
up over the same scene (a fade with Reduce Motion), and Home's own picture fades in
over the garden in 200 ms (at once with Reduce Motion). The column reads "Golden
Moments. Getting today ready." once; the dots are excluded from semantics.

A scene picture that is not decoded yet shows green paper (the scene fade colour)
with the same three dots, then the picture fades in over 200 ms.

### Idle hints

Idle hints (the "tap a picture to continue" prompt) are support prompts for the
**player**, not time limits. They must not set a timer, auto-advance the game state,
or dismiss any dialog automatically. The hint appears on a deliberate tap, stays until
the next tap, and can be dismissed without a consequence.

### Do's and Don'ts (Moments-specific)

- **Do** use `gmMFontFamily` (Atkinson) and `gmMDisplayFontFamily` (Charis SIL). Never
  set a Moments screen in Fraunces or Roboto.
- **Do** use `gmBuildMomentsTheme(area: ..., highContrast: ...)` for every screen and
  dialog in the Moments redesign path. Never mix legacy and Moments tokens on one screen.
- **Do** use `gmM*` constants and `moments-*` tokens. Never hardcode hex or size literals.
- **Don't** implement carer DARK mode. The player area's dark green is a fixed design
  choice, not a system dark mode; `MaterialApp.themeMode` stays `ThemeMode.light`.
- **Don't** show any score, timer, move count, streak, confetti, countdown or
  auto-closing dialog anywhere in the redesign path.

## References

- [DESIGN.md specification (Google Labs)](https://github.com/google-labs-code/design.md/blob/main/docs/spec.md), [designmd.app](https://designmd.app/) and [designmd.ai](https://designmd.ai/): format and agent usage.
- [WCAG 2.2](https://www.w3.org/TR/WCAG22/): 1.4.3/1.4.6 contrast, 1.4.11 non-text contrast, 2.2.1 timing adjustable, 2.3.1 flashes, 2.5.5/2.5.8 target size.
- [Apple HIG: Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility) and [Material 3 accessibility](https://m3.material.io/foundations/designing/overview).
- [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/): no essential timing, and not relying on color alone.
- [Fraunces](https://github.com/undercasetype/Fraunces) (SIL Open Font License 1.1) and [Roboto](https://github.com/googlefonts/roboto-classic): the two bundled families, with license texts beside the font files.
- [Atkinson Hyperlegible Next](https://github.com/googlefonts/atkinson-hyperlegible-next-fonts) (SIL Open Font License 1.1) and [Charis SIL](https://software.sil.org/charis/) (SIL Open Font License 1.1): the Moments redesign families, with license texts beside the font files.
- Systematic review of age-friendly mobile app design ([PMC12350549](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC12350549/)), touchscreen guidelines for older adults with dementia ([University of Twente](https://essay.utwente.nl/essays/95898)), and [making software accessible for users with dementia](https://discovery.dundee.ac.uk/en/publications/making-software-accessible-for-users-with-dementia/).
