#!/bin/bash
# Launches the app in many setups with the debug autopilot, takes screenshots,
# and fails if the app dies along the way.
# Usage: autoplay_screenshots.sh <simulator-udid> <path/to/App.app> <output-dir> [all|layout]
# "layout" only covers the screens that differ by phone size.
set -euo pipefail
UDID=$1; APP=$2; OUT=$3; SET=${4:-all}
BUNDLE=com.jasonskipper.fistbumpmania
mkdir -p "$OUT"
xcrun simctl install "$UDID" "$APP"

# shoot <name> <first wait> <shots> [launch arguments...]
shoot() {
  local name=$1 wait=$2 shots=$3 pid i
  shift 3
  pid=$(xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE" "$@" | awk '{print $NF}')
  sleep "$wait"
  for ((i = 1; i <= shots; i++)); do
    # Simulator apps are ordinary processes on the Mac.
    kill -0 "$pid" 2>/dev/null || { echo "::error::App crashed or quit during: $name"; exit 1; }
    xcrun simctl io "$UDID" screenshot "$OUT/$name-$i.png"
    ((i == shots)) || sleep 3
  done
}

# The first launch on a fresh simulator is slow; get it out of the way.
shoot warmup 15 1 -mode duel

shoot menu 4 1
shoot settings 4 1 -screen settings
shoot skins 4 1 -screen skins
shoot gameover 4 1 -mode boss -gameover

# Without the autopilot, lessons 1 and 2 wait for the player.
shoot lesson1 5 1 -mode duel -tutorial -lesson 1
shoot lesson2 7 1 -mode duel -tutorial -lesson 2
shoot lesson4 3 4 -mode duel -tutorial -lesson 4 -autoplay

if [ "$SET" = layout ]; then
  shoot bosses 4 1 -screen bosses
  shoot boss8-champ 3 3 -boss 8 -autoplay
  shoot fever 5 1 -mode boss -autoplay -fever
  shoot hazard-ice 4 2 -mode endless -autoplay -hazard ice
  xcrun simctl terminate "$UDID" "$BUNDLE"
  exit 0
fi

shoot endless 6 1 -mode endless -autoplay -skin flaming
shoot duel 6 1 -mode duel -autoplay -skin robot
shoot daily 6 1 -mode daily -autoplay -skin ice
shoot fever 5 2 -mode boss -autoplay -fever -skin golden

# The first shot of each usually catches its first-time tip.
for hazard in spike wind ice decoy; do
  shoot "hazard-$hazard" 4 3 -mode endless -autoplay -hazard "$hazard"
done

shoot boss2-tina 7 1 -boss 2 -autoplay
shoot boss4-bruno 3 2 -boss 4 -autoplay
shoot boss5-niko 7 2 -boss 5 -autoplay
shoot boss6-max 7 1 -boss 6 -autoplay
shoot boss8-champ 3 2 -boss 8 -autoplay
shoot bosses 4 1 -screen bosses

xcrun simctl terminate "$UDID" "$BUNDLE"
