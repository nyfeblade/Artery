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
block_rules = [r for r in rules if r["action"] == {"type": "block"}]
ignore_rules = [r for r in rules if r["action"] == {"type": "ignore-previous-rules"}]
assert len(ignore_rules) == 1
def matched(url):
    return any(re.search(rule["trigger"]["url-filter"], url, re.I) for rule in block_rules)
def excepted(url):
    return any(re.search(pat, url, re.I) for pat in ignore_rules[0]["trigger"]["if-top-url"])
for rule in block_rules:
    t = rule["trigger"]
    assert t["load-type"] == ["third-party"] and "document" not in t["resource-type"]
for url in ("https://doubleclick.net/", "http://ADS.A.DoubleClick.NET:8080/", "https://adservice.google.com./ad"):
    assert matched(url), url
for url in ("https://notdoubleclick.net/", "https://doubleclick.net.example/", "https://example.com/?doubleclick.net/",
            "https://example.com/sub.doubleclick.net/", "https://adservice.googleXcom/", "https://doubleclick.net@site.com/"):
    assert not matched(url), url
for url in ("https://example.org/", "http://EXAMPLE.ORG:8080/page", "https://docs.test./guide"):
    assert excepted(url), url
for url in ("https://sub.example.org/", "https://example.org.evil.com/", "https://notexample.org/",
            "https://evil.com/?example.org/", "https://example.org@evil.com/"):
    assert not excepted(url), url
print("PASS", len(block_rules), "generated rules + per-site exceptions, third-party scope, subdomain and URL boundaries")
PY
