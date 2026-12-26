#!/usr/bin/env bash
# Build a store release that carries the usage statistics config.
#
#   scripts/release_build.sh android [flutter args]    # app bundle, production flavor
#   scripts/release_build.sh ios-config [flutter args] # then archive in Xcode
#   scripts/release_build.sh ipa [flutter args]
#
# Reads TELEMETRY_ENDPOINT, TELEMETRY_KEY and TELEMETRY_KID from the
# environment (locally exported, or GitHub Actions secrets of the same names)
# and fails before building if one is missing or malformed. The values are
# never printed. They reach Flutter through a private temporary file that is
# removed on exit, so they are not on the command line or in the process list.
# See docs/specs/telemetry.md. Debug and profile builds do not need this.
#
# iOS store builds carry the Moments redesign (GM_REDESIGN=true) from 1.12.0 on.
# Android stays on the earlier interface until that is decided.
set -euo pipefail

target="${1:-}"
[ "$#" -gt 0 ] && shift

case "$target" in
  android) build=(flutter build appbundle --release --flavor production) ;;
  ios-config) build=(flutter build ios --release --no-codesign --config-only --dart-define=GM_REDESIGN=true) ;;
  ipa) build=(flutter build ipa --release --dart-define=GM_REDESIGN=true) ;;
  *)
    echo "usage: scripts/release_build.sh android|ios-config|ipa [flutter args]" >&2
    exit 2
    ;;
esac

fail() {
  echo "error: $1" >&2
  echo "A release build must carry the usage statistics config, or the" >&2
  echo "app would silently send nothing. Set TELEMETRY_ENDPOINT, TELEMETRY_KEY" >&2
  echo "and TELEMETRY_KID (see docs/specs/telemetry.md)." >&2
  exit 1
}

endpoint="${TELEMETRY_ENDPOINT:-}"
key="${TELEMETRY_KEY:-}"
kid="${TELEMETRY_KID:-}"

[ -n "$endpoint" ] || fail "TELEMETRY_ENDPOINT is not set."
[ -n "$key" ] || fail "TELEMETRY_KEY is not set."
[ -n "$kid" ] || fail "TELEMETRY_KID is not set."
[[ "$endpoint" =~ ^https://[A-Za-z0-9._-]+(:[0-9]{1,5})?$ ]] ||
  fail "TELEMETRY_ENDPOINT must be a base https URL such as https://telemetry.example.com."
[[ "$key" =~ ^[A-Za-z0-9_-]{43}$ ]] ||
  fail "TELEMETRY_KEY must be 43 base64url characters (32 bytes)."
[[ "$kid" =~ ^[A-Za-z0-9_-]{1,32}$ ]] ||
  fail "TELEMETRY_KID must be 1 to 32 letters, digits, - or _."

defines="$(mktemp)"
trap 'rm -f "$defines"' EXIT
chmod 600 "$defines"
printf '{"TELEMETRY_ENDPOINT":"%s","TELEMETRY_KEY":"%s","TELEMETRY_KID":"%s"}\n' \
  "$endpoint" "$key" "$kid" >"$defines"

"${build[@]}" "--dart-define-from-file=$defines" "$@"
