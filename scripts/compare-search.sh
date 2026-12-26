#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
mkdir -p .build/compare
cd .build/compare
printf 'Package {\n    name: "probe"\n    version: "0.1.0"\n    toolchain: "%s"\n    ffi: Ffi { symbols: ["probe_*"] }\n}\n' "$pin" > package.blood
# Extract the exact production scorer. The benchmark entry points stay out
# of the browser and this script adds no testing branches to the hot path.
{
  echo "namespace probe"
  sed -n '/^pub fn fuzzy(/,/^}/p' ../../core/search.blood
  cat ../../tests/matcher/bridge.template
} > scorer.blood
blood build probe --release --emit staticlib --emit-header probe.h -o probe.a
echo "Swift with the system substring routine"
swiftc -O -whole-module-optimization -target arm64-apple-macosx15.0 -import-objc-header probe.h ../../tests/matcher/Compare.swift probe.a -o compare
./compare
mv comparison.json general.json
echo "Swift with a scan specialized for short labels"
swiftc -D SHORT_LABELS -O -whole-module-optimization -target arm64-apple-macosx15.0 -import-objc-header probe.h ../../tests/matcher/Compare.swift probe.a -o compare-short
./compare-short
mv comparison.json short.json
echo "Swift with the same byte loop as Blood"
swiftc -D INLINE_COMPARE -O -whole-module-optimization -target arm64-apple-macosx15.0 -import-objc-header probe.h ../../tests/matcher/Compare.swift probe.a -o compare-loop
./compare-loop
mv comparison.json loop.json
