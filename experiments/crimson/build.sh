#!/bin/bash
set -euo pipefail
# Export pinned source without modifying either repository.
src=$(cd "$(dirname "$0")" && pwd)
artery=6dacf5867b02dd19ea6fc82fe33ee14560537ef2
crimson=181965611a67e3a5380c694bbf55530e0423856e
root=$(cd "${1:-$src/../..}" && pwd)
stage=$(mktemp -d "${TMPDIR:-/tmp}/artery-preview.XXXXXXXX")
echo "Working directory $stage"
cd "$root"
source scripts/toolchain.sh
test "$(blood --version | awk '{print $2}')" = 0.0.25
if [ -n "${2:-}" ]; then
    engine=$(cd "$2" && pwd)
else
    engine="$stage/upstream"
    git init -q "$engine"
    git -C "$engine" fetch --depth=1 https://github.com/nyfeblade/crimson-browser.git "$crimson"
fi
git -C "$engine" archive "$crimson" workspace.blood package.lock apps pkg LICENSE | tar -x -C "$stage"
mkdir -p "$stage/apps/artery" "$stage/bin"
git -C "$root" archive "$artery" core package.blood native/Artery.icns 'native/Art/Artery Dark.png' 'native/Art/Flight Dark.png' LICENSE licenses/Blood.txt | tar -x -C "$stage/apps/artery"
cd "$stage"
# The lockfile belongs to the upstream workspace. Add the local executable after fetching.
blood pkg fetch --frozen
git apply --no-index "$src/live-input.patch"
git apply --no-index "$src/shell.patch"
python3 -B "$src/stage.py"
blood --db .blood/store-preview check apps/artery
blood --db .blood/store-preview build apps/artery --release -o bin/ArteryCrimson
bash "$src/package.sh"
ditto -c -k --keepParent "Artery Crimson.app" Artery-Crimson-mac-arm64.zip
mkdir verify
ditto -x -k Artery-Crimson-mac-arm64.zip verify
codesign --verify --strict --deep --verbose=2 "verify/Artery Crimson.app"
cmp "Artery Crimson.app/Contents/MacOS/ArteryCrimson" "verify/Artery Crimson.app/Contents/MacOS/ArteryCrimson"
shasum -a 256 Artery-Crimson-mac-arm64.zip "Artery Crimson.app/Contents/MacOS/ArteryCrimson" > SHA256SUMS
shasum -a 256 -c SHA256SUMS
echo "$stage/Artery Crimson.app"
