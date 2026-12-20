#!/usr/bin/env bash
# Finds the Xcode workspace/project under <dir>, archives it for iOS devices without
# code signing, and writes the built .app path to $GITHUB_ENV as APP_PATH.
# Usage: build-xcode.sh <dir>
# Env:   SCHEME (empty = auto), CONFIGURATION (default Release), BUILD_DIR
set -euo pipefail

SEARCH_DIR="$(cd "${1:?usage: build-xcode.sh <dir>}" && pwd)"
CONFIGURATION="${CONFIGURATION:-Release}"
BUILD_DIR="${BUILD_DIR:-${RUNNER_TEMP:-/tmp}/xcode}"
mkdir -p "$BUILD_DIR"

# Shallowest match of a bundle type, skipping dependency/build folders.
find_bundle() {
  find "$SEARCH_DIR" -maxdepth 3 \
    \( -name node_modules -o -name Pods -o -name build -o -name .build -o -name .git \
       -o -name .swiftpm -o -name DerivedData -o -name '*.xcodeproj' -a ! -name "$1" \) -prune -o \
    -name "$1" -type d -print -prune \
    | awk -F/ '{ print NF "\t" $0 }' | sort -n | head -n 1 | cut -f2-
}

WORKSPACE="$(find_bundle '*.xcworkspace')"
PROJECT="$(find_bundle '*.xcodeproj')"
if [ -n "$WORKSPACE" ]; then
  TARGET=(-workspace "$WORKSPACE"); MAIN="$WORKSPACE"
elif [ -n "$PROJECT" ]; then
  TARGET=(-project "$PROJECT"); MAIN="$PROJECT"
else
  echo "::error::No .xcworkspace or .xcodeproj found under $SEARCH_DIR"; exit 1
fi
echo "Using ${TARGET[*]}"

if [ -z "${SCHEME:-}" ]; then
  SCHEMES="$(xcodebuild -list -json "${TARGET[@]}" 2>/dev/null | jq -r '(.workspace // .project).schemes[]?')"
  NAME="$(basename "$MAIN")"; NAME="${NAME%.*}"
  if grep -qxF "$NAME" <<<"$SCHEMES"; then
    SCHEME="$NAME"
  else
    SCHEME="$(grep -v '^Pods' <<<"$SCHEMES" | head -n 1 || true)"
  fi
  [ -n "$SCHEME" ] || { echo "::error::No scheme found. Set the 'scheme' input."; exit 1; }
  echo -e "Available schemes:\n$SCHEMES"
fi
echo "Scheme: $SCHEME | Configuration: $CONFIGURATION"

ARCHIVE="$BUILD_DIR/App.xcarchive"
LOG="$BUILD_DIR/xcodebuild.log"
CMD=(xcodebuild "${TARGET[@]}"
  -scheme "$SCHEME"
  -configuration "$CONFIGURATION"
  -destination 'generic/platform=iOS'
  -archivePath "$ARCHIVE"
  -derivedDataPath "$BUILD_DIR/DerivedData"
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""
  ENABLE_USER_SCRIPT_SANDBOXING=NO ONLY_ACTIVE_ARCH=NO
  archive)

if command -v xcbeautify >/dev/null; then
  "${CMD[@]}" 2>&1 | tee "$LOG" | xcbeautify
else
  "${CMD[@]}" 2>&1 | tee "$LOG"
fi

APP="$(find "$ARCHIVE/Products/Applications" -maxdepth 1 -name '*.app' 2>/dev/null | head -n 1)"
[ -n "$APP" ] || APP="$(find "$ARCHIVE/Products" -maxdepth 5 -name '*.app' -not -path '*/PlugIns/*' | head -n 1)"
[ -n "$APP" ] || { echo "::error::Archive succeeded but no .app was found in $ARCHIVE"; exit 1; }

echo "Built: $APP"
echo "APP_PATH=$APP" >> "${GITHUB_ENV:-/dev/null}"
