#!/bin/bash
#
# bundle-app.sh — Build a double-clickable Psychobunnies.app inside a release
# folder that already contains Platformer.jar, lib/ and new-assets/.
#
# The produced app:
#   * embeds its own x86_64 Temurin 8 JRE (downloaded from Adoptium, cached),
#   * launches the game under Rosetta with an explicit classpath so the loose
#     LWJGL 2.9.3 in lib/ is used instead of the stale copy inside the fat jar.
#
# This script also extracts the audio libraries (ibxm, jorbis, jogg, tinylinepp)
# that exist only inside Platformer.jar into lib/, since the launcher's classpath
# references them.
#
# Usage: bundle-app.sh <release-dir> <version>
#
set -euo pipefail

# --- Constants --------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Adoptium "latest GA" redirector for the x86_64 macOS Temurin 8 JRE.
JRE_URL="https://api.adoptium.net/v3/binary/latest/8/ga/mac/x64/jre/hotspot/normal/eclipse"
JRE_CACHE="$REPO_ROOT/.jre-cache"
JRE_TARBALL="$JRE_CACHE/temurin8-jre-x64-mac.tar.gz"
JRE_HOME="$JRE_CACHE/jre"            # normalized: contains Contents/Home/bin/java

# Audio libs bundled only inside the fat jar; the launcher classpath needs them loose.
AUDIO_LIBS=(ibxm.jar jorbis-0.0.15.jar jogg-0.0.7.jar tinylinepp.jar)

# --- Args -------------------------------------------------------------------
RELEASE_DIR="${1:?Usage: bundle-app.sh <release-dir> <version>}"
VERSION="${2:?Usage: bundle-app.sh <release-dir> <version>}"
RELEASE_DIR="$(cd "$RELEASE_DIR" && pwd)"
APP="$RELEASE_DIR/Psychobunnies.app"

[ -f "$RELEASE_DIR/Platformer.jar" ] || { echo "ERROR: $RELEASE_DIR/Platformer.jar not found." >&2; exit 1; }
[ -d "$RELEASE_DIR/lib" ]            || { echo "ERROR: $RELEASE_DIR/lib not found." >&2; exit 1; }

# --- 1. Download + cache the bundled JRE ------------------------------------
ensure_jre() {
    if [ -x "$JRE_HOME/Contents/Home/bin/java" ]; then
        echo "Using cached JRE at $JRE_HOME"
        return
    fi
    mkdir -p "$JRE_CACHE"
    if [ ! -s "$JRE_TARBALL" ]; then
        echo "Downloading x86_64 Temurin 8 JRE..."
        curl -fSL "$JRE_URL" -o "$JRE_TARBALL"
    fi
    echo "Extracting JRE..."
    local tmp; tmp="$(mktemp -d)"
    tar -xzf "$JRE_TARBALL" -C "$tmp"
    local javabin
    javabin="$(find "$tmp" -type f -path '*/Contents/Home/bin/java' | head -1)"
    [ -n "$javabin" ] || { echo "ERROR: java not found inside JRE tarball." >&2; exit 1; }
    # javabin = <top>/Contents/Home/bin/java  ->  <top> is three levels up from bin.
    local top; top="$(cd "$(dirname "$javabin")/../../.." && pwd)"
    rm -rf "$JRE_HOME"
    mv "$top" "$JRE_HOME"
    rm -rf "$tmp"
}

# --- 2. Extract audio libs into lib/ ----------------------------------------
extract_audio_libs() {
    echo "Extracting audio libraries into lib/ ..."
    unzip -o -q "$RELEASE_DIR/Platformer.jar" "${AUDIO_LIBS[@]}" -d "$RELEASE_DIR/lib"
}

# --- 3. Assemble the .app ---------------------------------------------------
build_app() {
    echo "Building $APP ..."
    rm -rf "$APP"
    mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

    sed "s/@VERSION@/$VERSION/g" "$SCRIPT_DIR/Info.plist" > "$APP/Contents/Info.plist"
    cp "$SCRIPT_DIR/appIcon.icns" "$APP/Contents/Resources/appIcon.icns"
    cp "$SCRIPT_DIR/launcher.sh" "$APP/Contents/MacOS/Psychobunnies"
    chmod +x "$APP/Contents/MacOS/Psychobunnies"

    echo "Embedding JRE into the app ..."
    mkdir -p "$APP/Contents/Resources/jre"
    cp -a "$JRE_HOME/Contents" "$APP/Contents/Resources/jre/Contents"

    # Ad-hoc sign so locally built copies run cleanly (notarization is out of scope).
    if command -v codesign >/dev/null 2>&1; then
        codesign --force --deep --sign - "$APP" >/dev/null 2>&1 \
            && echo "Ad-hoc signed the app." \
            || echo "(codesign skipped — app will still run locally)"
    fi
}

ensure_jre
extract_audio_libs
build_app

echo "Done: $APP"
