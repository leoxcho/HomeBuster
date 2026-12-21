#!/bin/bash
set -eu
cd "$(dirname "$0")"
export COPYFILE_DISABLE=1
A=HomeBuster.app
identifier=local.homebuster.store
flags=(-O -whole-module-optimization)
sources=()
for f in *.swift; do
  if [[ "$f" != Smoke.swift ]]; then sources+=("$f"); fi
done
if [[ "${HB_TEST:-0}" == 1 ]]; then
  A=.build/Test.app
  identifier=local.homebuster.store.tests
  flags=(-O -D HB_TEST)
  sources+=(Smoke.swift)
fi
mkdir -p .build
if [[ -e "$A" ]]; then
  mv "$A" "$(mktemp -d .build/previous.XXXXXX)/"
fi
mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
cat > "$A/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIconFile</key><string>HomeBuster.icns</string>
<key>CFBundleExecutable</key><string>HomeBuster</string>
<key>CFBundleIdentifier</key><string>local.homebuster.store</string>
<key>CFBundleName</key><string>HomeBuster</string>
<key>CFBundleShortVersionString</key><string>1.4.0</string>
<key>CFBundleVersion</key><string>6</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSLocalNetworkUsageDescription</key><string>Connect to friends when you host or join a store.</string>
<key>NSBonjourServices</key><array><string>_homebuster._tcp</string><string>_homebuster._udp</string></array>
</dict></plist>
PLIST
plutil -replace CFBundleIdentifier -string "$identifier" "$A/Contents/Info.plist"
swiftc -module-cache-path ".build/$identifier-cache" -swift-version 5 -target arm64-apple-macos14 "${flags[@]}" -file-prefix-map "$PWD"=. "${sources[@]}" -o "$A/Contents/MacOS/HomeBuster"
cp -X HomeBuster.icns "$A/Contents/Resources/"
strip -x "$A/Contents/MacOS/HomeBuster"
codesign --force --sign - --timestamp=none "$A"
codesign --verify --strict --deep "$A"
