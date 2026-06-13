#!/bin/bash
#
# Cross-platform command-line launcher (Linux, and macOS via the system Java).
# macOS users should normally double-click Psychobunnies.app instead, which
# bundles its own Java runtime; this script requires Java 8 on PATH.
#
# Uses an explicit classpath with the loose LWJGL jar rather than
# `-jar Platformer.jar`, because the fat jar embeds an older LWJGL whose native
# interface version no longer matches the natives shipped in lib/.
#
cd "$(dirname "$0")"

CP="Platformer.jar"
CP="$CP:lib/lwjgl.jar:lib/lwjgl_util.jar"
CP="$CP:lib/ibxm.jar:lib/jorbis-0.0.15.jar:lib/jogg-0.0.7.jar:lib/tinylinepp.jar"
CP="$CP:lib/jinput.jar:lib/guava-13.0.1.jar"

exec java -cp "$CP" -Djava.library.path=lib com.gravity.root.PlatformerGame "$@"
