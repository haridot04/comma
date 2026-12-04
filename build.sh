#!/bin/sh
# Builds comma.app next to this script.
set -e
cd "$(dirname "$0")"
mkdir -p comma.app/Contents/MacOS comma.app/Contents/Resources
cp Info.plist comma.app/Contents/
cp comma.icns comma.app/Contents/Resources/
swiftc -O -swift-version 5 -target "$(uname -m)-apple-macos14.0" Sources/*.swift -o comma.app/Contents/MacOS/comma

# A real certificate keeps the Accessibility permission across rebuilds.
# To sign without one, run: SIGN_WITH=- ./build.sh (then re-grant the permission after each build).
identity=${SIGN_WITH:-$(security find-identity -v -p codesigning | awk 'NR==1 && /"/ {print $2}')}
identity=${identity:--}
[ "$identity" = "-" ] || echo "Signing. If macOS asks for your Mac password, enter it and choose Always Allow."
codesign --force --sign "$identity" comma.app
echo "Built comma.app"
