#!/bin/bash
# Builds dist/Docktown.app. VERSION and SPARKLE_PUBLIC_KEY are optional.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="${VERSION:-0}"
flags=(-c release --arch arm64 --arch x86_64)
swift build "${flags[@]}"
bin="$(swift build "${flags[@]}" --show-bin-path)"

app=dist/Docktown.app
rm -rf dist
mkdir -p "$app/Contents/MacOS" "$app/Contents/Frameworks"
cp "$bin/Docktown" "$app/Contents/MacOS/"
cp -R "$bin/Sparkle.framework" "$app/Contents/Frameworks/"
install_name_tool -add_rpath @executable_path/../Frameworks "$app/Contents/MacOS/Docktown"

plist="$app/Contents/Info.plist"
cat > "$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Docktown</string>
<key>CFBundleIdentifier</key><string>io.github.cmdr-duckworthy.docktown</string>
<key>CFBundleName</key><string>Docktown</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>SUFeedURL</key><string>https://github.com/Cmdr-duckworthy/docktown/releases/latest/download/appcast.xml</string>
<key>SUEnableAutomaticChecks</key><true/>
<key>SUAutomaticallyUpdate</key><true/>
</dict></plist>
PLIST
if [ -n "${SPARKLE_PUBLIC_KEY:-}" ]; then
  /usr/libexec/PlistBuddy -c "Add :SUPublicEDKey string $SPARKLE_PUBLIC_KEY" "$plist"
fi

# Ad-hoc signature: there is no paid Apple Developer account.
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
