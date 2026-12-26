#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
blood check
blood lint
scripts/test.sh
scripts/package.sh
python3 tests/sandbox.py
target="$PWD/../Artery.app"
ditto -c -k --keepParent "$target" .build/Artery-mac-arm64.zip
unzip -tq .build/Artery-mac-arm64.zip
mv .build/Artery-mac-arm64.zip ../Artery-mac-arm64.zip
shasum -a 256 ../Artery-mac-arm64.zip
