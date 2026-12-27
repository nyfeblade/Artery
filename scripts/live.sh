#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
prefix=live
if [[ "${1:-}" == "--commands" ]]; then
    export ARTERY_LIVE_PALETTE=1
    prefix=live-commands
fi
scripts/build.sh --release --test
for count in 2 10 100; do
    ARTERY_LIVE="$count" python3 tests/web.py
    python3 tests/analyze.py ".build/$prefix-$count.json"
done
