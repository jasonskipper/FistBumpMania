#!/bin/bash
# Launches each game mode with the debug autopilot, takes screenshots, and
# fails if the app dies along the way.
# Usage: autoplay_screenshots.sh <simulator-udid> <path/to/App.app> <output-dir>
set -euo pipefail
UDID=$1; APP=$2; OUT=$3
BUNDLE=com.jasonskipper.fistbumpmania
mkdir -p "$OUT"
xcrun simctl install "$UDID" "$APP"

launch() {  # prints the app's process id
  xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE" "$@" | awk '{print $NF}'
}
check_alive() {  # simulator apps are ordinary processes on the Mac
  kill -0 "$1" 2>/dev/null || { echo "::error::App crashed or quit during: $2"; exit 1; }
}

pid=$(launch)
sleep 6
check_alive "$pid" menu
xcrun simctl io "$UDID" screenshot "$OUT/menu.png"

for mode in endless boss duel daily; do
  pid=$(launch -mode "$mode" -autoplay)
  sleep 8
  for shot in 1 2 3 4; do
    sleep 4
    check_alive "$pid" "$mode"
    xcrun simctl io "$UDID" screenshot "$OUT/$mode-$shot.png"
  done
done
xcrun simctl terminate "$UDID" "$BUNDLE"
