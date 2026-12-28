#!/bin/bash
# Prepare offline app resources from the original PNGs. Only opaque
# wallpapers use HEIC. Keep every pixel dimension and all alpha channels.
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:?expected a new artwork directory}
mkdir -p "$out/Small"
for theme in Light Dark; do
    cp "native/Art/Artery $theme.png" "$out/"
done
for name in "Flight Light" "Flight Dark" "Bloom Light" "Bloom Dark" \
            "Axis Light" "Axis Dark" "Artery Title" "Artery Split"; do
    cp "native/Art/Small/$name.png" "$out/Small/"
    # The fine red folds lose chroma detail at lower encoder settings.
    quality=90
    if [[ "$name" == Flight* ]]; then quality=100; fi
    /usr/bin/sips -s format heic -s formatOptions "$quality" "native/Art/$name.png" --out "$out/$name.heic" >/dev/null
    test -s "$out/$name.heic"
done
