#!/bin/bash
# Local, command-line WebKit integration check. Build a separate, non-
# activating entry point. Never start Artery or attach a view to a window.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
mkdir -p .build
root=$(mktemp -d "$PWD/.build/detached-webkit.XXXXXXXX")
trap 'rm -rf "$root"' EXIT
mkdir "$root/app" "$root/rules"
cp -R native/objc package.lock "$root/"
printf 'Workspace { members: ["app","objc"], toolchain: "%s" }\n' "$pin" > "$root/workspace.blood"
# Substitute only the host list. Use the unmodified matcher and compiler.
mkdir "$root/app/core"
for f in core/*.blood; do
    if [[ "$f" != core/ad_domains.blood ]]; then cp "$f" "$root/app/core/"; fi
done
for f in native/*.blood; do
    if [[ "$f" != native/main.blood && "$f" != native/driver_checks.blood ]]; then cp "$f" "$root/app/"; fi
done
# Historical commands are fixtures only. This executable uses a
# standalone entry point, so explicitly include their test helpers here.
cp core/retired_tools_tests.blood "$root/app/legacy_core.blood"
cp native/retired_tools_tests.blood "$root/app/legacy_host.blood"
cp tests/detached_webkit.blood.in "$root/app/main.blood"
cp tests/daily_login.blood.in "$root/app/daily_login.blood"
cp tests/detached_popup.blood.in "$root/app/popup.blood"
cp tests/detached_startup.blood.in "$root/app/startup.blood"
cp tests/detached_provider.blood.in "$root/app/provider.blood"
cp tests/detached_background.blood.in "$root/app/background.blood"
cp tests/detached_links.blood.in "$root/app/links.blood"
cp tests/detached_keys.blood.in "$root/app/keys.blood"
cp tests/detached_quotes.blood.in "$root/app/quotes.blood"
cp tests/detached_logins.blood.in "$root/app/login_checks.blood"
cp tests/detached_passkeys.blood.in "$root/app/passkey_checks.blood"
cp tests/detached_protected.blood.in "$root/app/protected_checks.blood"
cp tests/detached_vault_mac.blood.in "$root/app/vault_mac.blood"
cp tests/detached_vault.blood.in "$root/app/vault_checks.blood"
cp tests/detached_practice.blood.in "$root/app/examples.blood"
cp tests/detached_relaunch.blood.in "$root/app/relaunch.blood"
# Only the opt-in live runs use the detached window ownership adapter.
# All default tests and both browser builds use the real foreground gate.
if [[ "${1:-}" == "--practice-logins" || "${1:-}" == "--account-relaunch" ]]; then
    cp tests/detached_practice_window.blood.in "$root/app/practice_window.blood"
fi
cp tests/detached_ime.blood.in "$root/app/ime.blood"
sed '/"@indirect"/a\
            "SecKeychainOpen", "SecKeychainUnlock", "SecKeychainSetUserInteractionAllowed",\
            "postNotificationName:object:", "urlForWebExtensionContext:", "artery_test_access_state", "artery_test_access_request", "artery_test_popup", "artery_test_dialog", "arteryTestDialog:reply:", "arteryTestConfirm:reply:", "artery_test_ime_focus", "UiMetalView", "initWithFrame:", "setShellHandle:", "interpretKeyEvents:", "setMarkedText:selectedRange:replacementRange:", "insertText:replacementRange:", "unmarkText", "selectedRange", "markedRange",\
            "CIDetector", "CIImage", "detectorOfType:context:options:", "imageWithData:", "featuresInImage:", "messageString",\
            "pasteboardWithUniqueName", "releaseGlobally", "dataForType:",\
            "nextEventMatchingMask:untilDate:inMode:dequeue:", "characters", "artery_test_key_sink", "artery_test_key_flag", "artery_test_key_scale", "artery_test_wheel_field", "artery_test_wheel_delta", "artery_test_key_object", "artery_test_key_forward",\
            "arteryWebLink:reply:", "NSAppleEventDescriptor", "appleEventWithEventClass:eventID:targetDescriptor:returnID:transactionID:", "descriptorWithString:", "setParamDescriptor:forKeyword:",\
            "removeDataStoreForIdentifier:completionHandler:", "activationPolicy", "storeWithURL:", "currentRunLoop", "runUntilDate:", "dateWithTimeIntervalSinceNow:",
' native/package.blood > "$root/app/package.blood"
(
    cd "$root"
    blood build artery.main --frozen -o "$root/check"
)
# Repeat only the isolated account and recovery tests. Public sites are
# opt-in and never part of this loop or the regular packaging checks.
if [[ "${1:-}" == "--daily-use" ]]; then
    python3 tests/detached_webkit.py "$root/check" "$root/rules" --daily-use
    exit 0
fi
# Run the synthetic Keychain and WebKit login in its own sandbox. This
# entry point never creates a window or reads the user's browser profile.
login="$root/ArteryLoginCheck.app"
mkdir -p "$login/Contents/MacOS"
cp "$root/check" "$login/Contents/MacOS/ArteryLoginCheck"
cat > "$login/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>dev.artery.login-check</string>
<key>CFBundleExecutable</key><string>ArteryLoginCheck</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSBackgroundOnly</key><true/>
</dict></plist>
PLIST
scripts/pack-art.sh "$login/Contents/Resources/Art"
cp native/Artery.icns "$login/Contents/Resources/"
python3 scripts/pack-resources.py "$login/Contents/Resources"
codesign --force --sign - --entitlements native/Artery.entitlements "$login"
if [[ "${1:-}" == "--account-relaunch" ]]; then
    # Opt in to exactly one dummy registration and a fresh-process login.
    python3 tests/account_relaunch.py "$login/Contents/MacOS/ArteryLoginCheck"
    exit 0
fi
if [[ -z "${1:-}" || "${1:-}" == "--vault" ]]; then
    "$login/Contents/MacOS/ArteryLoginCheck" --vault
    if [[ -n "${1:-}" ]]; then exit 0; fi
fi
if [[ "${1:-}" == "--login-fields" ]]; then
    # Start a new sandboxed process for every first-document check.
    for round in {1..10}; do
        "$login/Contents/MacOS/ArteryLoginCheck" --login-fields
        echo "Round $round complete"
    done
    exit 0
fi
if [[ "${1:-}" == "--public-pages" ]]; then
    "$login/Contents/MacOS/ArteryLoginCheck" --public-pages
    exit 0
fi
if [[ "${1:-}" == "--practice-logins" ]]; then
    "$login/Contents/MacOS/ArteryLoginCheck" --practice-logins
    exit 0
fi
"$login/Contents/MacOS/ArteryLoginCheck" --login-preview
python3 tests/detached_webkit.py "$root/check" "$root/rules"
