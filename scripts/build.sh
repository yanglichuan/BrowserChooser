#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="build/浏览器切换.app"
flags=()
if [[ ${1:-} == --screenshots ]]; then
    app="build/Preview.app"
    flags=(-D SNAPSHOTS)
fi
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Resources/Info.plist "$app/Contents/"
cp Resources/AppIcon.icns "$app/Contents/Resources/"
swiftc -module-cache-path build/cache -target "$(uname -m)-apple-macosx14.0" \
    ${flags[@]+"${flags[@]}"} Sources/main.swift -o "$app/Contents/MacOS/BrowserChooser"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
if [[ ${1:-} == --screenshots ]]; then
    "$app/Contents/MacOS/BrowserChooser"
fi
