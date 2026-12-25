#!/bin/bash
# Boots a large and a small iPhone simulator. Writes their ids to <dir>/sim-large and
# <dir>/sim-small, then creates <dir>/booted (or <dir>/boot-failed).
set -euo pipefail
DIR=$1
trap 'touch "$DIR/boot-failed"' ERR
cd "$(dirname "$0")/.."
for phone in large small; do
  UDID=$(python3 scripts/pick_simulator.py "$phone")
  echo "$UDID" > "$DIR/sim-$phone"
  xcrun simctl boot "$UDID"
done
for phone in large small; do
  xcrun simctl bootstatus "$(cat "$DIR/sim-$phone")" -b
done
touch "$DIR/booted"
