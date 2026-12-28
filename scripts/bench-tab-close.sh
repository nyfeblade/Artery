#!/bin/bash
# Run from a full Git checkout. No app, WebKit views or windows are created.
# The release build times only the Blood duplicate cleanup and its Rewind snapshot.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
revision=24104e01d325b60cf0debfc3e178a90279e8e145
mkdir -p .build
dir=$(mktemp -d "$PWD/.build/tab-close.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
cp -R core package.lock "$dir/"
sed 's/"blood_mac_nswindow"/"clock_gettime_nsec_np", "blood_mac_nswindow"/' package.blood > "$dir/package.blood"
# Compile both versions in one executable, sharing all other code.
cat tests/tab_close.blood.in > "$dir/main.blood"
git show "$revision:core/duplicate_tabs.blood" | sed '1d;s/\.duplicates(/.old_duplicates(/g;s/duplicate_tab_count/old_duplicate_tab_count/g' >> "$dir/main.blood"
cd "$dir"
blood build artery.main --frozen --release -o closebench >&2
./closebench 2>samples || { cat samples >&2; exit 1; }
python3 - <<'PY'
from pathlib import Path
from statistics import median
import csv
import sys

rows = [line.split() for line in Path('samples').read_text().splitlines()]
if len(rows) != 48:
    raise SystemExit("Expected eight runs per size and version")
writer = csv.writer(sys.stdout, lineterminator="\n")
writer.writerow(["tabs", "implementation", "nanoseconds"])
for n, old, ns in rows:
    writer.writerow([n, "0.76" if old == "true" else "current", ns])
for size in ("100", "1000", "10000"):
    for variant in ("true", "false"):
        values = [int(t) for n, old, t in rows if n == size and old == variant]
        assert len(values) == 8 and min(values) > 0
        label = "0.76" if variant == "true" else "current"
        print(f"{size} tabs · {label} · {median(values)/1e6:.6f} ms median", file=sys.stderr)
PY
