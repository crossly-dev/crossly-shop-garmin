#!/usr/bin/env python3
"""Checks devices.json and manifest.xml against the device files of the installed Connect IQ SDK.

Runs inside the CI image. Fails when a supported watch is unknown to the SDK, has less app memory than the app
needs, has no glance, or asks for another launcher icon size than devices.json says.
Usage: check_devices.py [devices-dir]   (default ~/.Garmin/ConnectIQ/Devices)
"""
import json
import os
import re
import sys

MIN_APP_MEMORY = 512 * 1024
MIN_GLANCE_MEMORY = 64 * 1024

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
devices_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/.Garmin/ConnectIQ/Devices")
devices = json.load(open(os.path.join(root, "devices.json"), encoding="utf-8"))
manifest = open(os.path.join(root, "manifest.xml"), encoding="utf-8").read()
products = re.findall(r'<iq:product id="([^"]+)"', manifest)

errors = []
if products != [device["id"] for device in devices]:
    errors.append("manifest.xml products differ from devices.json: run node scripts/generate.mjs")

print("| Device | Screen | App memory | Glance | Background | Icon | Connect IQ |")
print("| --- | --- | --- | --- | --- | --- | --- |")
for device in devices:
    path = os.path.join(devices_dir, device["id"], "compiler.json")
    if not os.path.exists(path):
        errors.append(f'{device["id"]}: not in the SDK device files')
        continue
    info = json.load(open(path, encoding="utf-8"))
    memory = {entry["type"]: entry.get("memoryLimit", 0) for entry in info.get("appTypes", [])}
    app = memory.get("watchApp", 0)
    glance = memory.get("glance", 0)
    icon = info.get("launcherIcon", {})
    versions = [part.get("connectIQVersion", "") for part in info.get("partNumbers", [])]
    latest = max(versions, key=lambda v: [int(n) for n in v.split(".") if n.isdigit()]) if versions else "?"
    print(f'| {info.get("displayName", device["id"])} (`{device["id"]}`) | {info.get("deviceFamily", "?")} | {app // 1024} KB '
          f'| {glance // 1024} KB | {memory.get("background", 0) // 1024} KB | {icon.get("width")}x{icon.get("height")} | {latest} |')
    if app < MIN_APP_MEMORY:
        errors.append(f'{device["id"]}: {app} bytes of app memory, needs {MIN_APP_MEMORY}')
    if glance < MIN_GLANCE_MEMORY:
        errors.append(f'{device["id"]}: {glance} bytes of glance memory, needs {MIN_GLANCE_MEMORY}')
    if "widget" in memory:
        errors.append(f'{device["id"]}: still has a separate widget type, so a watch app has no glance there')
    if icon.get("width") != device["icon"] or icon.get("height") != device["icon"]:
        errors.append(f'{device["id"]}: launcher icon is {icon.get("width")}x{icon.get("height")}, devices.json says {device["icon"]}')

if errors:
    print("\n".join("ERROR: " + error for error in errors), file=sys.stderr)
    sys.exit(1)
print(f"\n{len(devices)} devices checked.")
