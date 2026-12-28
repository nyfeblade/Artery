#!/bin/bash
set -euo pipefail
# Run in the isolated build directory.
src=$(cd "$(dirname "$0")" && pwd)
app="Artery Crimson.app"
binary="$app/Contents/MacOS/ArteryCrimson"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp bin/ArteryCrimson "$binary"
cp apps/artery/native/Artery.icns "$app/Contents/Resources/"
cp apps/artery/LICENSE "$app/Contents/Resources/Artery.txt"
cp apps/artery/licenses/Blood.txt "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/Crimson.txt"
cp "$src/Info.plist" "$app/Contents/"
plutil -lint "$app/Contents/Info.plist" "$src/Artery.entitlements"
codesign --force --sign - --entitlements "$src/Artery.entitlements" "$app"
codesign --verify --deep --strict --verbose=2 "$app"
otool -L "$binary" > linkage.txt
if grep -Ei 'WebKit|Chromium|JavaScriptCore' linkage.txt; then exit 65; fi
file "$binary"
"$binary" --verify 2>&1 | tee check-bundle.log
