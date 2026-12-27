#!/bin/bash
# Rebuilds addons/meta_account/meta_account.aar, the store build's age check. Run tools/build.sh once first.
set -e
cd "$(dirname "$0")"; HERE="$PWD"; CACHE="$HOME/Library/Caches/dinotag-build"; B="$CACHE/project/android/build"; W="$CACHE/meta"
export JAVA_HOME=/opt/homebrew/opt/openjdk@17 ANDROID_HOME=/opt/homebrew/share/android-commandlinetools
mkdir -p "$W"; rsync -a --delete --exclude /build --exclude /.gradle --exclude /godot.jar "$HERE/" "$W/"
unzip -p "$B/libs/release/godot-lib.template_release.aar" classes.jar > "$W/godot.jar"
AGP=$(grep -oE "androidGradlePlugin *: *'[^']+'" "$B/config.gradle" | cut -d"'" -f2)
bash "$B/gradlew" -p "$W" -q assembleRelease "-PAGP=$AGP" "-PGODOT_JAR=$W/godot.jar"
cp "$W"/build/outputs/aar/*-release.aar "$HERE/../../addons/meta_account/meta_account.aar"; echo "BUILT meta_account.aar"
