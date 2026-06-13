#!/bin/bash
#
# Psychobunnies.app launcher (this file is the bundle's CFBundleExecutable).
#
# Responsibilities:
#   1. Locate the release folder that holds Platformer.jar, lib/ and new-assets/
#      (the "folder layout": those files live next to the .app, not inside it).
#   2. Run the game with the x86_64 Java 8 runtime bundled inside this .app,
#      under Rosetta 2, because the LWJGL/OpenAL native libraries are x86_64-only.
#   3. Use an EXPLICIT classpath with the up-to-date loose LWJGL 2.9.3 jar rather
#      than `-jar Platformer.jar`. The fat jar embeds an older LWJGL (2.8.5) whose
#      native interface version (23) no longer matches the bundled natives (25),
#      which would otherwise crash with a LinkageError.
#
set -eu

# Resolve bundle locations. $0 -> <app>/Contents/MacOS/Psychobunnies
here="$(cd "$(dirname "$0")" && pwd)"      # <app>/Contents/MacOS
app="$(cd "$here/../.." && pwd)"           # <app> (Psychobunnies.app)
gamedir="$(cd "$app/.." && pwd)"           # folder containing the .app + game files
java="$here/../Resources/jre/Contents/Home/bin/java"

alert() { /usr/bin/osascript -e "display alert \"Psychobunnies\" message \"$1\"" >/dev/null 2>&1 || true; }

# The bundled JRE is x86_64; on Apple Silicon it needs Rosetta 2.
if [ "$(/usr/bin/uname -m)" = "arm64" ] && ! /usr/bin/pgrep -q oahd; then
    alert "This game needs Rosetta 2. Open Terminal and run:\n\nsoftwareupdate --install-rosetta --agree-to-license\n\nThen reopen Psychobunnies."
    echo "Rosetta 2 is not installed." >&2
    exit 1
fi

if [ ! -x "$java" ]; then
    alert "The bundled Java runtime is missing from this app. Please rebuild it with build-mac-app.sh."
    echo "Bundled JRE not found at: $java" >&2
    exit 1
fi

if [ ! -f "$gamedir/Platformer.jar" ]; then
    alert "Game files were not found next to the app. Keep Psychobunnies.app in the same folder as Platformer.jar, lib/ and new-assets/."
    echo "Platformer.jar not found in: $gamedir" >&2
    exit 1
fi

# Game assets (new-assets/) are loaded relative to the working directory.
cd "$gamedir"

# Explicit, version-consistent classpath (loose LWJGL 2.9.3 + audio libs in lib/).
cp="Platformer.jar"
cp="$cp:lib/lwjgl.jar:lib/lwjgl_util.jar"
cp="$cp:lib/ibxm.jar:lib/jorbis-0.0.15.jar:lib/jogg-0.0.7.jar:lib/tinylinepp.jar"
cp="$cp:lib/jinput.jar:lib/guava-13.0.1.jar"

exec /usr/bin/arch -x86_64 "$java" \
    -cp "$cp" \
    -Djava.library.path=lib \
    com.gravity.root.PlatformerGame "$@"
