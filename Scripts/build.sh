#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build dist
xcodebuild build -project macos-dock-cc-v2.xcodeproj -scheme macos-dock-cc-v2 -configuration Release -derivedDataPath build/Release -destination 'generic/platform=macOS' ONLY_ACTIVE_ARCH=NO ARCHS='arm64 x86_64' CODE_SIGNING_ALLOWED=NO 2>&1 | tee build/release.log | awk '/error:|BUILD SUCCEEDED|BUILD FAILED/'
stage="$(mktemp -d "$PWD/build/stage.XXXXXXXX")"
app="$stage/流光 Dock.app"
ditto 'build/Release/Build/Products/Release/流光 Dock.app' "$app"
cp LICENSE TRADEMARK.md "$app/Contents/Resources/"
lipo -verify_arch arm64 x86_64 "$app/Contents/MacOS/流光 Dock"
codesign --force --sign - "$app"
codesign --verify --strict --deep "$app"
ln -s /Applications "$stage/Applications"
cp LICENSE TRADEMARK.md README.md "$stage/"
revision="$(git rev-parse HEAD 2>/dev/null || echo main)"
echo "https://github.com/yaa668/LumaDock/tree/$revision" > "$stage/SOURCE.txt"
out='dist/流光 Dock-V1.0.0.dmg'
hdiutil create -ov -volname '流光 Dock' -srcfolder "$stage" -format UDZO "$out"
hdiutil verify "$out"
shasum -a 256 "$out"
