#!/bin/bash
# Builds DinoTag.apk (Quest) and DinoTag-Windows.exe (PC). Say "quest" or "windows" to build just one, or "store" for the file to upload to Meta. The build happens in a cache folder so it doesn't fill iCloud with temporary files.
set -e
cd "$(dirname "$0")/.."; HERE="$PWD"
OUT="$HOME/Library/Caches/dinotag-build"
export JAVA_HOME=/opt/homebrew/opt/openjdk@17
# A private clone of Godot with its own settings, so your normal Godot settings are never changed
G="$OUT/godot"; mkdir -p "$G/editor_data" "$OUT/project"; touch "$G/._sc_"
[ -d "$G/Godot.app" ] || cp -Rc /Applications/Godot.app "$G/"
GODOT="$G/Godot.app/Contents/MacOS/Godot"
ln -sfn "$HOME/Library/Application Support/Godot/export_templates" "$G/editor_data/export_templates"
cat > "$G/editor_data/editor_settings-4.7.tres" <<X
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "/opt/homebrew/share/android-commandlinetools"
export/android/debug_keystore = "$OUT/key"
export/android/debug_keystore_pass = "unused"
X
rsync -a --delete --exclude /art --exclude /android --exclude /signing --exclude /store --exclude '*.apk' --exclude '*.exe' "$HERE/" "$OUT/project/"
cp "$HERE/signing/dinotag.keystore" "$OUT/key"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$OUT/key" GODOT_ANDROID_KEYSTORE_RELEASE_USER=dinotag GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$HERE/signing/password.txt")"
cd "$OUT/project"
if [ "${1:-all}" = store ]; then
  "$GODOT" --headless --xr-mode off --path . --export-release QuestStore "$OUT/DinoTag-Store.apk"
  cp "$OUT/DinoTag-Store.apk" "$HERE/DinoTag-Store.apk"; echo "BUILT DinoTag-Store.apk"; exit 0
fi
if [ "${1:-all}" != windows ]; then
  EXTRA=""; [ -d android/build ] || EXTRA="--install-android-build-template"
  "$GODOT" --headless --xr-mode off --path . $EXTRA --export-release Quest "$OUT/DinoTag.apk"
  cp "$OUT/DinoTag.apk" "$HERE/DinoTag.apk"; echo "BUILT DinoTag.apk"
fi
if [ "${1:-all}" != quest ]; then
  "$GODOT" --headless --xr-mode off --path . --export-release Windows "$OUT/DinoTag-Windows.exe"
  cp "$OUT/DinoTag-Windows.exe" "$HERE/DinoTag-Windows.exe"; echo "BUILT DinoTag-Windows.exe"
fi
echo ALLDONE
