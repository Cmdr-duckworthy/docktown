#!/bin/bash
# From dist/Docktown.app: the DMG people install, the zip the app updates from, and their checksums.
set -euo pipefail
cd "$(dirname "$0")/../dist"
rm -rf dmg Docktown.dmg Docktown.zip
mkdir dmg
cp -R Docktown.app dmg/
ln -s /Applications dmg/Applications
hdiutil create -volname Docktown -srcfolder dmg -format UDZO Docktown.dmg
rm -rf dmg
ditto -c -k --keepParent Docktown.app Docktown.zip
shasum -a 256 Docktown.dmg Docktown.zip > SHA256SUMS
