#!/usr/bin/env python3
"""Prints the UDID of an iPhone simulator on the newest installed iOS runtime."""
import json
import re
import subprocess
import sys

out = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"])
best = None
for runtime, devices in json.loads(out)["devices"].items():
    m = re.search(r"\.iOS-(\d+)-(\d+)", runtime)
    if not m:
        continue
    version = (int(m[1]), int(m[2]))
    for d in devices:
        if d["name"].startswith("iPhone") and (best is None or version > best[0]):
            best = (version, d)
if best is None:
    sys.exit("No available iPhone simulator found")
print(f"Using {best[1]['name']} (iOS {best[0][0]}.{best[0][1]})", file=sys.stderr)
print(best[1]["udid"])
