#!/bin/bash
# Boots an iPhone simulator, waits until it is ready, and writes its id to a file.
# Usage: boot_simulator.sh large|small <id-file>
set -euo pipefail
UDID=$(python3 "$(dirname "$0")/pick_simulator.py" "$1")
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b
echo "$UDID" > "$2"
