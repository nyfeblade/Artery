#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh
mkdir -p .build
app=.build/Artery.app
if [[ "$*" == *--test* ]]; then app=.build/ArteryTests.app; fi
mkdir -p "$app/Contents/"{MacOS,Resources,Frameworks}
cp mac/Info.plist "$app/Contents/"
mkdir -p "$app/Contents/Resources/Licenses"
cp LICENSE "$app/Contents/Resources/Licenses/Artery.txt"
cp licenses/Blood.txt "$app/Contents/Resources/Licenses/Blood.txt"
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
blood build artery "$mode" --emit cdylib --emit-header .build/ArteryCore.h -o "$app/Contents/Frameworks/libArtery.dylib"
codesign --force --sign - "$app/Contents/Frameworks/libArtery.dylib"
swiftc -swift-version 5 -target arm64-apple-macosx15.0 "${flags[@]}" -import-objc-header .build/ArteryCore.h \
    mac/*.swift "$app/Contents/Frameworks/libArtery.dylib" -Xlinker -rpath -Xlinker @executable_path/../Frameworks -framework WebKit -framework AppKit -o "$app/Contents/MacOS/Artery"
if [[ "$*" == *--test* ]]; then
    plutil -replace CFBundleIdentifier -string dev.artery.browser.tests "$app/Contents/Info.plist"
    codesign --force --sign - "$app"
else
    codesign --force --sign - --entitlements mac/Artery.entitlements "$app"
fi
codesign --verify --strict "$app"
