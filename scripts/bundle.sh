#!/bin/bash
# Builds dist/Docktown.app.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="$(tr -d '[:space:]' < VERSION)"
flags=(-c release --arch arm64 --arch x86_64)
swift build "${flags[@]}"
bin="$(swift build "${flags[@]}" --show-bin-path)"

app=dist/Docktown.app
rm -rf dist
mkdir -p "$app/Contents/MacOS"
cp "$bin/Docktown" "$app/Contents/MacOS/"

plist="$app/Contents/Info.plist"
cat > "$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Docktown</string>
<key>CFBundleIdentifier</key><string>io.github.cmdr-duckworthy.docktown</string>
<key>CFBundleName</key><string>Docktown</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSCalendarsFullAccessUsageDescription</key><string>The town throws a party on every birthday in your calendar. It only looks for birthdays, and nothing leaves your Mac.</string>
<key>NSCalendarsUsageDescription</key><string>The town throws a party on every birthday in your calendar. It only looks for birthdays, and nothing leaves your Mac.</string>
</dict></plist>
PLIST
# Ad-hoc signature: there is no paid Apple Developer account.
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
