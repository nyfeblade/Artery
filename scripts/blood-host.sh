#!/bin/bash
# Build the standalone macOS host with Blood. Use the same core and locked
# dependencies as the desktop alpha, with separate FFI declarations.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
case "${1:-}" in
    --test|--test-frames|--test-provider|--driver) diagnostics=1 ;;
    ""|--no-windows) diagnostics=0 ;;
    *) echo "Unknown host build mode" >&2; exit 2 ;;
esac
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
# Keep automation, synthetic permission callbacks and test URL handling
# in the diagnostic target. The event loop is shared with the normal app.
for src in native/*.blood; do
    case "$src" in
        native/smoke.blood|native/*_checks.blood|native/login_fixture.blood|native/capture_fixture.blood)
            if (( ! diagnostics )); then continue; fi ;;
    esac
    cp "$src" "$stage/src/app/"
done
if (( ! diagnostics )); then
    cp native/production.blood.in "$stage/src/app/production.blood"
    # Blood permits wiring external services only at the entry point.
    sed -i '' 's/, LoginFixture, CaptureFixture } {/ } {/' "$stage/src/app/main.blood"
fi
cp -R native/objc package.lock "$stage/src/"
printf 'Workspace { members: ["app","objc"], toolchain: "%s" }\n' "$pin" > "$stage/src/workspace.blood"
cp native/Info.plist "$app/Contents/"
cp native/Artery.icns "$app/Contents/Resources/"
scripts/pack-art.sh "$app/Contents/Resources/Art"
python3 scripts/pack-resources.py "$app/Contents/Resources"
cp LICENSE "$app/Contents/Resources/Licenses/Artery.txt"
cp licenses/Blood.txt licenses/Unicode.txt "$app/Contents/Resources/Licenses/"
if [[ "${1:-}" == "--test-provider" ]]; then
    python3 tests/blood_providers.py --stage "$stage/src/app"
elif [[ "${1:-}" == "--test-frames" ]]; then
    python3 tests/window_frames.py --stage "$stage/src/app" "${@:2}"
fi
(
    cd "$stage/src"
    blood check --frozen
    blood lint --frozen
    link=full
    if (( diagnostics )); then link=thin; fi
    blood build artery.main --frozen --release --opt z --lto "$link" -o "$bin"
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
if (( diagnostics )); then dest="$PWD/.build/Artery Diagnostics.app"; fi
if [[ -e "$dest" ]]; then
    [[ ! -L "$dest" && $(plutil -extract CFBundleIdentifier raw "$dest/Contents/Info.plist") == dev.artery.bloodhost ]]
    mv "$dest" "$stage/previous.app"
fi
mv "$app" "$dest"
echo "$dest"
