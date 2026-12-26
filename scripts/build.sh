#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.blood/bin:$PATH"
mkdir -p .build
app=.build/Artery.app
if [[ "$*" == *--test* ]]; then app=.build/ArteryTests.app; fi
mkdir -p "$app/Contents/"{MacOS,Resources}
cp mac/Info.plist "$app/Contents/"
if [[ ! -f .build/Artery.icns || scripts/icon.swift -nt .build/Artery.icns ]]; then
    mkdir -p .build/Artery.iconset
    swift scripts/icon.swift
    iconutil -c icns .build/Artery.iconset -o .build/Artery.icns
fi
cp .build/Artery.icns "$app/Contents/Resources/"
flags=(-Onone)
mode=--dev
if [[ "$*" == *--release* ]]; then flags=(-O -whole-module-optimization); mode=--release; fi
if [[ "$*" == *--test* ]]; then flags+=(-D TESTING tests/*.swift); fi
blood build artery "$mode" --emit staticlib --emit-header .build/ArteryCore.h -o .build/libartery.a
swiftc -swift-version 5 -target arm64-apple-macosx15.0 "${flags[@]}" -import-objc-header .build/ArteryCore.h \
    mac/*.swift .build/libartery.a -framework WebKit -framework AppKit -o "$app/Contents/MacOS/Artery"
if [[ "$*" == *--test* ]]; then
    plutil -replace CFBundleIdentifier -string dev.artery.browser.tests "$app/Contents/Info.plist"
    codesign --force --sign - --options runtime "$app"
else
    codesign --force --sign - --options runtime --entitlements mac/Artery.entitlements "$app"
fi
codesign --verify --strict "$app"
