#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
app=build/trackpad-follow/TrackpadFollow.app
rm -rf build
mkdir -p $app/Contents/MacOS
cp Info.plist $app/Contents/
swiftc -swift-version 5 -O -target arm64-apple-macos14 main.swift -o $app/Contents/MacOS/trackpad-follow
codesign -s - -f $app
cp install.sh build/trackpad-follow/
(cd build && zip -qry trackpad-follow.zip trackpad-follow)
echo build/trackpad-follow.zip
