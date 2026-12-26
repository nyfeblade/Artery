#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/build.sh --release
target="$PWD/../Artery.app"
if [[ -d "$target" ]] && [[ "$(defaults read "$target/Contents/Info" CFBundleIdentifier)" != "dev.artery.browser" ]]; then
    echo "Refusing to replace an unrelated app." >&2
    exit 1
fi
ditto .build/Artery.app "$target"
codesign --verify --strict --verbose "$target"
