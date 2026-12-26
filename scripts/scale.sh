#!/bin/bash
# Run the restored-tabs workload. A local Git checkout can additionally
# rebuild the 0.5.0 app with its matching header and the same workload.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
scripts/build.sh --release --test
unset ARTERY_REFERENCE
if [[ "${1:-}" == --compare ]]; then
    revision=81fc58a0a799da4ec756e8245be1fd17d09b8227
    ref=.build/ReferenceTests.app
    dir=$(mktemp -d "$PWD/.build/reference.XXXXXX")
    git archive "$revision" core mac scripts tests package.blood package.lock | tar -x -C "$dir"
    diff -u "$dir/tests/Scale.swift" tests/Scale.swift
    (
        cd "$dir"
        scripts/build.sh --release --test
        sed -n '/^typedef struct artery_/,/^} artery_/p; /^extern .* artery_/p' .build/ArteryCore.h > api.txt
        diff -u tests/api.txt api.txt
    )
    ditto "$dir/.build/ArteryTests.app" "$ref"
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
