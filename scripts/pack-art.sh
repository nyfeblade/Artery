#!/bin/bash
# Encode from the original PNGs on each build. Keep full wallpaper
# dimensions and store the transparent wordmarks at their upload size.
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:?expected a new artwork directory}
mkdir -p "$out/Small"
for theme in Light Dark; do
    # Keep in sync with load_picture in native/art.blood.
    /usr/bin/sips -z 130 780 "native/Art/Artery $theme.png" --out "$out/Artery $theme.png" >/dev/null
    test -s "$out/Artery $theme.png"
done
for name in "Flight Light" "Flight Dark" "Bloom Light" "Bloom Dark" \
            "Axis Light" "Axis Dark" "Artery Title" "Artery Split"; do
    cp "native/Art/Small/$name.png" "$out/Small/"
    # The fine red folds lose chroma detail at lower encoder settings.
    quality=80
    if [[ "$name" == Flight* ]]; then quality=90; fi
    /usr/bin/sips -s format heic -s formatOptions "$quality" "native/Art/$name.png" --out "$out/$name.heic" >/dev/null
    test -s "$out/$name.heic"
done
