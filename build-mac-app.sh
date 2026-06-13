#!/bin/bash
#
# build-mac-app.sh — Build a ready-to-run macOS folder containing a
# double-clickable Psychobunnies.app with an embedded Java 8 runtime.
#
# Output: build/Psychobunnies-mac/
#   Psychobunnies.app   (double-click this)
#   Platformer.jar, lib/, new-assets/   (game files, next to the app)
#
# Run from anywhere:  ./build-mac-app.sh
#
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="$ROOT/build/Psychobunnies-mac"
VERSION="$(cat "$ROOT/VERSION")"

echo "Assembling $OUT (version $VERSION) ..."
rm -rf "$OUT"
mkdir -p "$OUT"

cp "$ROOT/release/Platformer.jar" "$OUT/Platformer.jar"
cp "$ROOT/release/LICENSE"        "$OUT/LICENSE"
cp -a "$ROOT/Platformer/lib"        "$OUT/lib"
cp -a "$ROOT/Platformer/new-assets" "$OUT/new-assets"

# Strip source-only art (PSDs) to keep the build lean.
find "$OUT/new-assets" -name '*.psd' -delete

"$ROOT/macos/bundle-app.sh" "$OUT" "$VERSION"

echo
echo "Build complete."
echo "Double-click to play:  $OUT/Psychobunnies.app"
