#!/bin/sh
# Runs the tests. They use a fake server, so no API key is needed.
set -e
cd "$(dirname "$0")"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
swiftc -swift-version 5 -target "$(uname -m)-apple-macos14.0" Tests/main.swift \
  Sources/Settings.swift Sources/Hotkeys.swift Sources/Engine.swift Sources/Diff.swift Sources/Style.swift Sources/Popup.swift -o "$out/tests"
python3 Tests/server.py "$out/port" & server=$!
trap 'kill $server; wait $server 2>/dev/null; rm -rf "$out"' EXIT
while [ ! -s "$out/port" ]; do sleep 0.1; done
"$out/tests" "$(cat "$out/port")" "$@"
