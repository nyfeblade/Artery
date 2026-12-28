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
cp tests/workspace_search.blood.in "$dir/main.blood"
cd "$dir"
blood build artery.main --frozen --release -o searchbench >&2
echo "tabs build_p50_ns build_p95_ns filter_p50_ns filter_p95_ns total_p50_ns total_p95_ns"
./searchbench 2>&1
