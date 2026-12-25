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

# The first launch on a fresh simulator is slow; get it out of the way.
pid=$(launch -mode endless -autoplay)
sleep 15
check_alive "$pid" "first launch"

pid=$(launch)
sleep 4
check_alive "$pid" menu
xcrun simctl io "$UDID" screenshot "$OUT/menu.png"

for screen in settings skins; do
  pid=$(launch -screen "$screen")
  sleep 4
  check_alive "$pid" "$screen"
  xcrun simctl io "$UDID" screenshot "$OUT/$screen.png"
done

for mode in endless boss; do
  pid=$(launch -mode "$mode" -gameover)
  sleep 4
  check_alive "$pid" "$mode game over"
  xcrun simctl io "$UDID" screenshot "$OUT/gameover-$mode.png"
done

for run in endless:flaming boss:golden duel:robot daily:ice; do
  mode=${run%:*}
  pid=$(launch -mode "$mode" -skin "${run#*:}" -autoplay)
  sleep 3
  for shot in 1 2 3; do
    sleep 4
    check_alive "$pid" "$mode"
    xcrun simctl io "$UDID" screenshot "$OUT/$mode-$shot.png"
  done
done
xcrun simctl terminate "$UDID" "$BUNDLE"
