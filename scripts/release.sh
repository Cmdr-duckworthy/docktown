#!/bin/bash
# Zips dist/Docktown.app and, given SPARKLE_PRIVATE_KEY, writes a signed appcast.xml next to it.
set -euo pipefail
cd "$(dirname "$0")/.."
ditto -c -k --keepParent dist/Docktown.app dist/Docktown.zip
[ -n "${SPARKLE_PRIVATE_KEY:-}" ] || exit 0

sign=.build/artifacts/sparkle/Sparkle/bin/sign_update
# prints: sparkle:edSignature="..." length="..."
signature="$(printf '%s' "$SPARKLE_PRIVATE_KEY" | "$sign" --ed-key-file - dist/Docktown.zip)"
cat > dist/appcast.xml <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
<channel><title>Docktown</title>
<item>
<title>0.1.$VERSION</title>
<sparkle:version>$VERSION</sparkle:version>
<sparkle:shortVersionString>0.1.$VERSION</sparkle:shortVersionString>
<sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
<enclosure url="https://github.com/Cmdr-duckworthy/docktown/releases/download/v0.1.$VERSION/Docktown.zip" type="application/octet-stream" $signature/>
</item>
</channel></rss>
XML
xmllint --noout dist/appcast.xml
