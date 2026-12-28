#!/bin/bash
# Time the search model in a release build. No UI, page loads or profile reads.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
mkdir -p .build
dir=$(mktemp -d "$PWD/.build/workspace-search.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
cp -R core package.lock "$dir/"
sed 's/"blood_mac_nswindow"/"clock_gettime_nsec_np", "blood_mac_nswindow"/' package.blood > "$dir/package.blood"
if [[ $# == 0 ]]; then
    cp tests/workspace_search.blood.in "$dir/main.blood"
    header="tabs build_p50_ns build_p95_ns filter_p50_ns filter_p95_ns total_p50_ns total_p95_ns"
elif [[ $# == 1 && "$1" == "--folders" ]]; then
    cp tests/bookmark_search.blood.in "$dir/main.blood"
    header="tabs folders warm_open_p50_ns warm_open_p95_ns search_p50_ns search_p95_ns picker_p50_ns picker_p95_ns destination_p50_ns destination_p95_ns"
else
    echo "Usage: scripts/bench-workspace-search.sh [--folders]" >&2
    exit 2
fi
cd "$dir"
blood build artery.main --frozen --release -o searchbench >&2
echo "$header"
./searchbench 2>&1
