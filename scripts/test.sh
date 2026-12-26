#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.blood/bin:$PATH"
blood test
scripts/build.sh --release --test
python3 tests/web.py
if [[ "$*" == *--bench* ]]; then
    for n in 1 10 100; do ARTERY_BENCH=$n python3 tests/web.py; done
fi
