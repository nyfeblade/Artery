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
    if [[ "$f" != native/main.blood ]]; then cp "$f" "$root/app/"; fi
done
cp tests/detached_webkit.blood.in "$root/app/main.blood"
cp tests/detached_startup.blood.in "$root/app/startup.blood"
cp tests/detached_provider.blood.in "$root/app/provider.blood"
cp tests/detached_background.blood.in "$root/app/background.blood"
cp tests/detached_links.blood.in "$root/app/links.blood"
cp tests/detached_keys.blood.in "$root/app/keys.blood"
cp tests/detached_quotes.blood.in "$root/app/quotes.blood"
cp tests/detached_ime.blood.in "$root/app/ime.blood"
sed '/"@indirect"/a\
            "artery_test_ime_focus", "UiMetalView", "initWithFrame:", "setShellHandle:", "interpretKeyEvents:", "setMarkedText:selectedRange:replacementRange:", "insertText:replacementRange:", "unmarkText", "selectedRange", "markedRange",\
            "pasteboardWithUniqueName", "releaseGlobally", "stringForType:",\
            "nextEventMatchingMask:untilDate:inMode:dequeue:", "characters", "artery_test_key_flag", "artery_test_key_object", "artery_test_key_forward",\
            "arteryWebLink:reply:", "NSAppleEventDescriptor", "appleEventWithEventClass:eventID:targetDescriptor:returnID:transactionID:", "descriptorWithString:", "setParamDescriptor:forKeyword:",\
            "dataStoreForIdentifier:", "removeDataStoreForIdentifier:completionHandler:", "activationPolicy", "storeWithURL:", "currentRunLoop", "runUntilDate:", "dateWithTimeIntervalSinceNow:", "requestMediaPlaybackStateWithCompletionHandler:",
' native/package.blood > "$root/app/package.blood"
(
    cd "$root"
    blood build artery.main --frozen -o "$root/check"
)
python3 tests/detached_webkit.py "$root/check" "$root/rules"
