#!/usr/bin/env python3
# Purpose: List the Connect IQ devices installed in the SDK image with their screen details.
#
# Reads ~/.Garmin/ConnectIQ/Devices/<id>/compiler.json and prints one line per device:
# id, width x height, shape, display type, watch-face support and max CIQ version.
# Usage: list-devices.py [--json] [devices-dir]
import json
import os
import sys


def load(devices_dir):
    rows = []
    for dev in sorted(os.listdir(devices_dir)):
        path = os.path.join(devices_dir, dev, "compiler.json")
        if not os.path.isfile(path):
            continue
        with open(path, encoding="utf-8") as fh:
            data = json.load(fh)
        res = data.get("resolution", {})
        versions = [p.get("connectIQVersion", "") for p in data.get("partNumbers", [])]
        types = [t.get("type") for t in data.get("appTypes", [])]
        rows.append({
            "id": dev,
            "name": data.get("displayName", ""),
            "width": res.get("width"),
            "height": res.get("height"),
            "shape": data.get("deviceFamily", "").split("-")[0] or data.get("screenShape", ""),
            "family": data.get("deviceFamily", ""),
            "display": data.get("displayType", ""),
            "bpp": data.get("bitsPerPixel"),
            "watchface": "watchFace" in types,
            "ciq": max(versions) if versions else "",
            "memory": next((t.get("memoryLimit") for t in data.get("appTypes", [])
                            if t.get("type") == "watchFace"), None),
        })
    return rows


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    devices_dir = args[0] if args else os.path.expanduser("~/.Garmin/ConnectIQ/Devices")
    rows = load(devices_dir)
    if "--json" in sys.argv:
        json.dump(rows, sys.stdout, indent=1)
        return
    for r in rows:
        print("{id:24} {width}x{height:<4} {family:28} {display:10} bpp={bpp} wf={watchface} "
              "ciq={ciq} mem={memory} {name}".format(**r))


if __name__ == "__main__":
    main()
