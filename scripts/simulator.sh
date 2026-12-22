#!/bin/sh
# simulator.sh runs the example in an iOS simulator: the token, a push with the app open, and a tap with the
# app in the background and closed. simctl sends the pushes, so it needs no key of Apple.
#
#   scripts/simulator.sh [<name of the simulator>]
#   BUNDLE_ID=<app> scripts/simulator.sh     another app that is installed there already

set -eu

cd "$(dirname "$0")/../Example"

name="${1:-iPhone 17e}"
bundle="${BUNDLE_ID:-in.clowk.onebillion.example}"

xcodegen --quiet

device="$(xcrun simctl list devices available | grep "    $name (" | head -n 1 | grep -oE '[0-9A-F-]{36}')"
payload="$(mktemp)"

cat > "$payload" <<'JSON'
{ "aps": { "alert": { "title": "Conta de luz", "body": "Vence amanhã" }, "sound": "default" }, "bill_id": "b_1" }
JSON

xcrun simctl bootstatus "$device" -b > /dev/null

while true; do
  xcrun simctl push "$device" "$bundle" "$payload" > /dev/null 2>&1 || true
  sleep 4
done &

pusher=$!

trap 'kill $pusher; rm -f "$payload"' EXIT

TEST_RUNNER_BUNDLE_ID="$bundle" xcodebuild test \
  -project Example.xcodeproj \
  -scheme Example \
  -destination "id=$device" \
  -derivedDataPath ../.build/example
