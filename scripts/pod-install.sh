#!/usr/bin/env bash
# Runs `pod install` in the folder holding a Podfile, using Bundler when a Gemfile is present.
# Usage: pod-install.sh <dir>   (no-op when <dir> has no Podfile)
set -euo pipefail

DIR="${1:?usage: pod-install.sh <dir>}"
[ -f "$DIR/Podfile" ] || { echo "No Podfile in $DIR, skipping pod install"; exit 0; }

cd "$DIR"
GEMFILE=""
for g in Gemfile ../Gemfile; do [ -f "$g" ] && { GEMFILE="$(cd "$(dirname "$g")" && pwd)/Gemfile"; break; }; done

if [ -n "$GEMFILE" ] && grep -q cocoapods "$GEMFILE"; then
  export BUNDLE_GEMFILE="$GEMFILE"
  bundle install
  bundle exec pod install --repo-update
else
  pod install --repo-update
fi
