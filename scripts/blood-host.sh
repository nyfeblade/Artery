#!/bin/bash
# Build the standalone macOS host with Blood. Use the same core and locked
# dependencies as the desktop alpha, with separate FFI declarations.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
mkdir -p .build
stage=$(mktemp -d "$PWD/.build/blood-host.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
if [[ "${1:-}" == "--no-windows" ]]; then
    echo "Background checks only. No browser windows will open."
    # Keep unrelated local files outside the package loader's input.
    mkdir "$stage/check"
    cp -R core package.blood package.lock "$stage/check/"
    (
        cd "$stage/check"
        blood test --frozen
        blood test --frozen --engine native
    )
    python3 tests/test_fixture_server.py
    python3 tests/test_window_frames.py
    python3 tests/test_passkey_profile.py
    scripts/check-ad-rules.sh
    scripts/check-webkit.sh
fi
app="$stage/Artery Blood.app"
bin="$app/Contents/MacOS/ArteryBlood"
mkdir -p "$app/Contents/"{MacOS,Resources/Licenses} "$stage/src"
mkdir "$stage/src/app"
cp -R core "$stage/src/app/"
cp native/*.blood "$stage/src/app/"
cp -R native/objc package.lock "$stage/src/"
printf 'Workspace { members: ["app","objc"], toolchain: "%s" }\n' "$pin" > "$stage/src/workspace.blood"
cp native/Info.plist "$app/Contents/"
cp native/Artery.icns "$app/Contents/Resources/"
mkdir "$app/Contents/Resources/Art"
cp native/Art/*.png "$app/Contents/Resources/Art/"
cp -R native/Art/Small "$app/Contents/Resources/Art/"
cp LICENSE "$app/Contents/Resources/Licenses/Artery.txt"
cp licenses/Blood.txt "$app/Contents/Resources/Licenses/"
if [[ "${1:-}" == "--test-provider" ]]; then
    python3 tests/blood_providers.py --stage "$stage/src/app"
elif [[ "${1:-}" == "--test-frames" ]]; then
    python3 tests/window_frames.py --stage "$stage/src/app" "${@:2}"
fi
(
    cd "$stage/src"
    blood check --frozen
    blood lint --frozen
    blood build artery.main --frozen --release -o "$bin"
)
if otool -L "$bin" | grep -Eq 'libswift|libArtery'; then
    echo "Unexpected desktop runtime dependency" >&2
    exit 1
fi
codesign --force --sign - --entitlements native/Artery.entitlements "$app"
codesign --verify --deep --strict --verbose "$app"
if [[ "${1:-}" == "--test-provider" ]]; then
    shift
    python3 tests/blood_providers.py "$app" "$@"
    exit 0
fi
if [[ "${1:-}" == "--test-frames" ]]; then
    shift
    python3 tests/blood_host.py "$bin" "$@" --frames
    exit 0
fi
if [[ "${1:-}" == "--test" ]]; then
    python3 tests/test_fixture_server.py
    python3 tests/test_window_frames.py
    python3 tests/test_passkey_profile.py
    python3 tests/blood_host.py "$bin"
    python3 tests/blood_host.py "$bin" wake
    python3 tests/blood_host.py "$bin" rapid
    python3 tests/blood_host.py "$bin" handoff
    python3 tests/blood_host.py "$bin" quick
    python3 tests/blood_host.py "$bin" memory
    python3 tests/blood_host.py "$bin" sweep
    python3 tests/blood_host.py "$bin" typing:10
    python3 tests/blood_host.py "$bin" last:10
    python3 tests/blood_host.py "$bin" last-typing:10
    python3 tests/blood_host.py "$bin" number-typing:10
    python3 tests/blood_host.py "$bin" keys:2
    python3 tests/blood_host.py "$bin" palette:2
    python3 tests/blood_host.py "$bin" split
    python3 tests/blood_host.py "$bin" find
    python3 tests/blood_host.py "$bin" navigation
    python3 tests/blood_host.py "$bin" trip
    python3 tests/blood_host.py "$bin" search
    python3 tests/blood_host.py "$bin" art
    python3 tests/blood_icons.py "$bin"
    python3 tests/blood_host.py "$bin" palette-icons:10
    python3 tests/blood_host.py "$bin" palette-typing:10
    python3 tests/blood_extensions.py "$app"
    python3 tests/blood_extensions.py "$app" --app
    python3 tests/blood_extensions.py "$app" --xpi
    python3 tests/blood_files.py "$app"
    python3 tests/blood_media.py "$app"
    python3 tests/blood_sites.py "$app"
    python3 tests/blood_bookmarks.py "$app"
    python3 tests/blood_login.py "$app"
    python3 tests/blood_profile.py "$app"
fi
dest="$PWD/.build/Artery Blood.app"
if [[ -e "$dest" ]]; then
    [[ ! -L "$dest" && $(plutil -extract CFBundleIdentifier raw "$dest/Contents/Info.plist") == dev.artery.bloodhost ]]
    mv "$dest" "$stage/previous.app"
fi
mv "$app" "$dest"
echo "$dest"
