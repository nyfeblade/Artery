#!/bin/bash
# Package the Git index, then compile and test only the extracted source.
# Both the source and the executable are local development artifacts.
set -euo pipefail
if [[ $# == 0 ]]; then
    checks=--test
elif [[ $# == 1 && "$1" == "--no-windows" ]]; then
    checks=--no-windows
else
    echo "Usage: scripts/blood-alpha.sh [--no-windows]" >&2
    exit 2
fi
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
mkdir -p .build
stage=$(mktemp -d "$PWD/.build/blood-alpha.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
mkdir "$stage"/{snapshot,unpacked,release}
tree=$(git write-tree)
echo "Packaging Git tree $tree"
git archive --format=tar "$tree" -- LICENSE licenses package.blood package.lock \
    native core scripts/blood-host.sh scripts/blood-icon.sh scripts/pack-art.sh scripts/toolchain.sh scripts/check-ad-rules.sh tests/content_rules.blood.in \
    scripts/check-webkit.sh scripts/check-passkeys.py tests/detached_webkit.blood.in tests/detached_popup.blood.in tests/detached_startup.blood.in tests/detached_provider.blood.in tests/detached_background.blood.in tests/detached_links.blood.in tests/detached_keys.blood.in tests/detached_quotes.blood.in tests/detached_ime.blood.in tests/detached_practice.blood.in tests/detached_logins.blood.in tests/detached_protected.blood.in tests/detached_webkit.py tests/fixture_provider.py \
    tests/fixture_server.py tests/test_fixture_server.py tests/test_passkey_profile.py \
    tests/window_frames.py tests/test_window_frames.py tests/window_marker.m \
    tests/blood_host.py tests/family.py tests/blood_profile.py tests/blood_files.py tests/blood_media.py tests/blood_sites.py tests/blood_bookmarks.py \
    tests/blood_icons.py tests/toolbar.html tests/blood_login.py tests/app-login.html tests/blood_extensions.py tests/provider_samples.py tests/extensions/fixture \
    tests/blood_providers.py tests/extensions/offline.blood.in tests/extensions/offline.ffi \
    scripts/bench-workspace-search.sh tests/workspace_search.blood.in tests/bookmark_search.blood.in \
    docs/blood-host.md docs/results/blood-host \
    | tar -xf - -C "$stage/snapshot"
cd "$stage"
mv snapshot Artery-Blood
if [[ -n "$(find Artery-Blood \( -type l -o -name '*.swift' -o -name '*.rs' -o -name '*.dylib' \) -print)" ]]; then
    echo "Unexpected files in standalone source" >&2
    exit 1
fi
cat >Artery-Blood/README.md <<'GUIDE'
# Artery Blood

See the [build guide and test results](docs/blood-host.md). This archive contains the standalone Blood host and shared core.

Use test pages and synthetic accounts only. Choose only trusted test apps or ZIP and XPI packages. A granted extension can read and change matching pages and transmit data.

Regular windows save tabs, history, bookmarks and site data locally. Press ⇧⌘N for a private window.

Build and run the core checks without opening windows.

```sh
blood pkg fetch
scripts/blood-host.sh --no-windows
```

The optional `scripts/blood-host.sh --test` run opens visible test windows and can take keyboard focus.
GUIDE
zip -q -X -r release/Artery-Blood-source.zip Artery-Blood
unzip -q release/Artery-Blood-source.zip -d unpacked
diff -qr Artery-Blood unpacked/Artery-Blood
(
    cd unpacked/Artery-Blood
    blood pkg fetch --offline
    scripts/blood-host.sh "$checks"
    mv ".build/Artery Blood.app" "$stage/release/"
)
cd release
if [[ "$checks" == "--no-windows" ]]; then
    echo "Preview build. The foreground browser suite was not run during packaging." > PREVIEW.txt
fi
app="Artery Blood.app"
exe="$app/Contents/MacOS/ArteryBlood"
if LC_ALL=C grep -aEq 'artery_watch_marker|SCShareableContent|ScreenCaptureKit' "$exe"; then
    echo "Unexpected window measurement code in the release executable" >&2
    exit 1
fi
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
ditto -c -k --keepParent "$app" Artery-Blood-mac-arm64.zip
bytes=$(stat -f %z Artery-Blood-mac-arm64.zip)
if (( bytes > 8000000 )); then
    echo "App ZIP exceeds 8,000,000 bytes ($bytes). Check the bundled resources." >&2
    exit 1
fi
echo "App ZIP $bytes bytes (limit 8000000)"
ditto -x -k Artery-Blood-mac-arm64.zip "$stage/check"
diff -qr "$app" "$stage/check/$app"
codesign --verify --deep --strict "$stage/check/$app"
shasum -a 256 *.zip "$app/Contents/MacOS/ArteryBlood" >SHA256SUMS
shasum -a 256 -c SHA256SUMS
out=$(mktemp -d "$stage/../Artery-Blood-$version.XXXXXXXX")
mv ./* "$out/"
(cd "$out" && pwd -P)
