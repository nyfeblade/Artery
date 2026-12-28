#!/bin/bash
# Run from a full Git checkout. No app, WebKit views or windows are created.
# The release build times only the Blood sort and its Rewind snapshot.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
revision=6dced48feb597cdceaa869d6cd84405f62b1ed8f
mkdir -p .build
dir=$(mktemp -d "$PWD/.build/domain-sort.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
cp -R core package.lock "$dir/"
sed 's/"blood_mac_nswindow"/"clock_gettime_nsec_np", "blood_mac_nswindow"/' package.blood > "$dir/package.blood"
# Compile both versions in one executable, sharing all other code.
cat tests/domain_sort.blood.in > "$dir/main.blood"
git show "$revision:core/rewind.blood" | sed -n '/^priv fn tab_domain_key/,$p' |
    sed 's/tab_domain_key/old_domain_key/g;s/sort_by_domain/old_sort_by_domain/g;s/sort_tabs_by_domain/old_sort_tabs_by_domain/g' >> "$dir/main.blood"
cd "$dir"
blood build artery.main --frozen --release -o sortbench >&2
./sortbench 2>samples || { cat samples >&2; exit 1; }
python3 - <<'PY'
from pathlib import Path
from statistics import median
import csv
import sys

rows = [line.split() for line in Path('samples').read_text().splitlines()]
if len(rows) != 36:
    raise SystemExit("Expected six runs per size and version")
writer = csv.writer(sys.stdout, lineterminator="\n")
writer.writerow(["tabs", "implementation", "nanoseconds"])
for n, old, ns in rows:
    writer.writerow([n, "0.72" if old == "true" else "current", ns])
for size in ("10", "100", "1000"):
    for variant in ("true", "false"):
        values = [int(t) for n, old, t in rows if n == size and old == variant]
        assert len(values) == 6 and min(values) > 0
        label = "0.72" if variant == "true" else "current"
        print(f"{size} tabs · {label} · {median(values)/1e6:.6f} ms median", file=sys.stderr)
PY
