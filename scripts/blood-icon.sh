#!/bin/bash
# Convert the supplied Split masters to the macOS icon container.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
stage=$(mktemp -d "$PWD/.build/split.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
folder="$stage/Artery.iconset"
mkdir "$folder"
for size in 16 32 128 256 512; do
    for scale in 1 2; do
        pixels=$((size*scale))
        suffix=""
        if [[ "$scale" == 2 ]]; then suffix="@2x"; fi
        file="$folder/icon_${size}x${size}${suffix}.png"
        if [[ "$pixels" -le 32 ]]; then
            cp "native/Art/Icon/Split $pixels.png" "$file"
        else
            sips -Z "$pixels" "native/Art/Icon/Split Liquid.png" --out "$file" >/dev/null
        fi
    done
done
iconutil -c icns "$folder" -o "$stage/Artery.icns"
mv "$stage/Artery.icns" native/Artery.icns
