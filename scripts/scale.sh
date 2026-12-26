#!/bin/bash
# Run the restored-tabs workload. A local Git checkout can additionally
# rebuild the 0.4.0 Blood library and run it against this same Swift host.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
scripts/build.sh --release --test
unset ARTERY_REFERENCE
if [[ "${1:-}" == --compare ]]; then
    revision=2f00770442e5c4f269187b6f0c8fb114e3a9db05
    ref=.build/ReferenceTests.app
    dir=$(mktemp -d "$PWD/.build/reference.XXXXXX")
    git archive "$revision" core package.blood package.lock | tar -x -C "$dir"
    (
        cd "$dir"
        blood build artery --release --emit cdylib --emit-header reference.h -o libArtery.dylib
        sed -n '/^typedef struct artery_/,/^} artery_/p; /^extern .* artery_/p' reference.h > api.txt
    )
    sed -n '/^typedef struct artery_/,/^} artery_/p; /^extern .* artery_/p' .build/ArteryCore.h > .build/current-api.txt
    diff -u .build/current-api.txt "$dir/api.txt"
    ditto .build/ArteryTests.app "$ref"
    cp "$dir/libArtery.dylib" "$ref/Contents/Frameworks/"
    codesign --force --sign - "$ref/Contents/Frameworks/libArtery.dylib"
    codesign --force --sign - "$ref"
    codesign --verify --deep --strict "$ref"
fi
measure_tabs() {
    echo "$1 / $2 records"
    ARTERY_REFERENCE="$3" ARTERY_SCALE="$2" python3 tests/web.py
    cp ".build/scale-$2.json" ".build/$1-$2.json"
}
measure_tabs after 1000 0
if [[ "${1:-}" == --compare ]]; then
    measure_tabs before 1000 1
    measure_tabs before 100 1
fi
measure_tabs after 100 0
