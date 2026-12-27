#!/bin/bash
# Compile the same Blood policy and WebKit bridge in a windowless helper.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
mkdir -p .build
root=$(mktemp -d "$PWD/.build/ad-rules.XXXXXXXX")
trap 'rm -rf "$root"' EXIT
mkdir "$root/app" "$root/rules"
cp -R native/objc package.lock "$root/"
printf 'Workspace { members: ["app","objc"], toolchain: "%s" }\n' "$pin" > "$root/workspace.blood"
cp core/{adblock,ad_domains}.blood native/ad_rules.blood "$root/app/"
# Exclude the app delegate entry points from this command-line binary.
sed '/@c_symbol/d; /PolicyBlock/d' native/cocoa.blood > "$root/app/cocoa.blood"
cp tests/content_rules.blood.in "$root/app/main.blood"
sed '/"@indirect"/a\
            "storeWithURL:", "currentRunLoop", "runUntilDate:", "dateWithTimeIntervalSinceNow:",
' native/package.blood > "$root/app/package.blood"
cd "$root"
blood build artery.main --frozen -o "$root/check"
"$root/check" "$root/rules" > "$root/compiled.json"
# Independent boundary checks for the exact patterns submitted to WebKit.
python3 - "$root/compiled.json" <<'PY'
import json, re, sys
from pathlib import Path
rules = json.loads(Path(sys.argv[1]).read_text())
def matched(url):
    return any(re.search(rule["trigger"]["url-filter"], url, re.I) for rule in rules)
for rule in rules:
    t = rule["trigger"]
    assert rule["action"] == {"type": "block"}
    assert t["load-type"] == ["third-party"] and "document" not in t["resource-type"]
for url in ("https://doubleclick.net/", "http://ADS.A.DoubleClick.NET:8080/", "https://adservice.google.com./ad"):
    assert matched(url), url
for url in ("https://notdoubleclick.net/", "https://doubleclick.net.example/", "https://example.com/?doubleclick.net/",
            "https://example.com/sub.doubleclick.net/", "https://adservice.googleXcom/", "https://doubleclick.net@site.com/"):
    assert not matched(url), url
print("PASS", len(rules), "generated rules, third-party scope, subdomain and URL boundaries")
PY
