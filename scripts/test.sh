#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
blood test
blood test --engine native
scripts/build.sh --release --test
sed -n '/^typedef struct artery_/,/^} artery_/p; /^extern .* artery_/p' .build/ArteryCore.h > .build/api.txt
diff -u tests/api.txt .build/api.txt
python3 tests/web.py
ARTERY_COMMANDS=1 python3 tests/web.py
ARTERY_URLS=1 python3 tests/web.py
ARTERY_TRANSFERS=1 python3 tests/web.py
ARTERY_SITES=1 python3 tests/web.py
ARTERY_APPEARANCE=1 python3 tests/web.py
ARTERY_TOOLBAR=1 python3 tests/web.py
ARTERY_SPLIT=1 python3 tests/web.py
ARTERY_BOOKMARKS=1 python3 tests/web.py
ARTERY_MEDIA=1 python3 tests/web.py
ARTERY_SIGN_IN=1 python3 tests/web.py
ARTERY_RECOVERY=1 python3 tests/web.py
ARTERY_EXTENSIONS=1 python3 tests/web.py
python3 tests/providers.py
ARTERY_WAKE=1 python3 tests/web.py
ARTERY_SCALE=1000 python3 tests/web.py
ARTERY_SCALE=1000 ARTERY_LARGE_LIBRARY=1 python3 tests/web.py
if [[ "$*" == *--bench* ]]; then
    for n in 1 10 100; do ARTERY_BENCH=$n python3 tests/web.py; done
fi
