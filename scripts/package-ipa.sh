#!/usr/bin/env bash
# Packs a .app into an unsigned (ad-hoc signed) .ipa and writes IPA_PATH / IPA_NAME to $GITHUB_ENV.
# Usage: package-ipa.sh <path/to/App.app> <output-dir>
set -euo pipefail

APP="${1:?usage: package-ipa.sh <app> <output-dir>}"
OUT_DIR="${2:?usage: package-ipa.sh <app> <output-dir>}"
[ -d "$APP" ] || { echo "::error::App not found: $APP"; exit 1; }

mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
NAME="$(basename "$APP" .app)"
STAGE="$(mktemp -d)"

mkdir -p "$STAGE/Payload"
cp -R "$APP" "$STAGE/Payload/"
# Ad-hoc signature (no certificate); sideloading tools re-sign it anyway.
codesign --force --deep --sign - "$STAGE/Payload/$NAME.app"

IPA="$OUT_DIR/$NAME.ipa"
rm -f "$IPA"
(cd "$STAGE" && zip -qry "$IPA" Payload)
ls -lh "$IPA"

PLIST="$APP/Info.plist"
read_plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$PLIST" 2>/dev/null || echo "-"; }
{
  echo "### $NAME.ipa"
  echo "| Field | Value |"
  echo "|---|---|"
  echo "| Bundle ID | \`$(read_plist CFBundleIdentifier)\` |"
  echo "| Version | $(read_plist CFBundleShortVersionString) ($(read_plist CFBundleVersion)) |"
  echo "| Min iOS | $(read_plist MinimumOSVersion) |"
  echo "| Size | $(du -h "$IPA" | cut -f1) |"
} >> "${GITHUB_STEP_SUMMARY:-/dev/null}"

{
  echo "IPA_PATH=$IPA"
  echo "IPA_NAME=$NAME"
} >> "${GITHUB_ENV:-/dev/null}"
