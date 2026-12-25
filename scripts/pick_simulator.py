#!/usr/bin/env python3
"""Prints the UDID of an iPhone simulator on the newest installed iOS runtime.

Usage: pick_simulator.py [large|small]
large: the first iPhone Xcode set up. small: an iPhone SE, created if needed.
"""
import json
import re
import subprocess
import sys


def simctl(*args):
    return subprocess.check_output(["xcrun", "simctl", *args], text=True)


small = sys.argv[1:] == ["small"]
best = None
for runtime, devices in json.loads(simctl("list", "devices", "available", "-j"))["devices"].items():
    m = re.search(r"\.iOS-(\d+)-(\d+)", runtime)
    phones = [d for d in devices if d["name"].startswith("iPhone")]
    if m and phones:
        version = (int(m[1]), int(m[2]))
        if best is None or version > best[0]:
            best = (version, runtime, phones)
if best is None:
    sys.exit("No available iPhone simulator found")
version, runtime, phones = best
if small:
    name = "iPhone SE (3rd generation)"
    udid = next((d["udid"] for d in phones if d["name"] == name), None)
    if udid is None:
        udid = simctl("create", name, "com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation", runtime).strip()
else:
    name, udid = phones[0]["name"], phones[0]["udid"]
print(f"Using {name} (iOS {version[0]}.{version[1]})", file=sys.stderr)
print(udid)
