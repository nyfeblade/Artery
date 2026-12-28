#!/bin/bash
# Release-mode Blood UI scene and profile worker, with no app launch.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
mkdir -p .build
root=$(mktemp -d "$PWD/.build/bench-checkpoint.XXXXXXXX")
trap 'rm -rf "$root"' EXIT
mkdir "$root/app"
cp -R native/objc package.lock "$root/"
printf 'Workspace { members: ["app","objc"], toolchain: "%s" }\n' "$pin" > "$root/workspace.blood"
cp -R core native/*.blood "$root/app/"
cp tests/checkpoint_input.blood.in "$root/app/main.blood"
cd "$root"
blood build artery.main --release --frozen -o bench >&2
./bench "$@" 2>&1
