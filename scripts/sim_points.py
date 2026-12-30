#!/usr/bin/env python3
"""Prints where to click in the simulator window for a device: the screen centre and the hardware buttons.

Reads the device's simulator.json from the SDK device files. Output: one "name x y" line per point, in pixels of
the device image (the simulator draws the image unscaled under its menu bar).
Usage: sim_points.py <device-id> [devices-dir]
"""
import json
import os
import sys

device = sys.argv[1]
devices_dir = sys.argv[2] if len(sys.argv) > 2 else os.path.expanduser("~/.Garmin/ConnectIQ/Devices")
info = json.load(open(os.path.join(devices_dir, device, "simulator.json"), encoding="utf-8"))


def centre(location):
    return int(location["x"] + location["width"] / 2), int(location["y"] + location["height"] / 2)


display = info.get("display", {})
if "location" in display:
    print("screen %d %d" % centre(display["location"]))
    # Where the app's glance sits when the simulator starts: the upper third of the display.
    location = display["location"]
    print("glance %d %d" % (int(location["x"] + location["width"] / 2), int(location["y"] + location["height"] * 0.3)))
    # A swipe up on a touch screen: press at "swipefrom", drag to "swipeto" (see scripts/screens.sh).
    print("swipefrom %d %d" % (int(location["x"] + location["width"] / 2), int(location["y"] + location["height"] * 0.70)))
    print("swipeto %d %d" % (int(location["x"] + location["width"] / 2), int(location["y"] + location["height"] * 0.30)))
for key in info.get("keys", []):
    if "location" not in key:
        continue
    name = key.get("behavior") or key.get("id") or "key"
    print("%s %d %d" % ((name,) + centre(key["location"])))
    if key.get("id") and key.get("id") != name:
        print("%s %d %d" % ((key["id"],) + centre(key["location"])))
