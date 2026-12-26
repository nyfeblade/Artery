#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/build.sh --release --test
for count in 2 10 100; do
    ARTERY_LIVE="$count" python3 tests/web.py
    python3 tests/analyze.py ".build/live-$count.json"
done
