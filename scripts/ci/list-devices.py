#!/usr/bin/env python3
# Purpose: List Garmin devices and pick the watches Flux supports and tests.
#
#   list-devices.py [devices-dir]
#       Print every device in the SDK image (~/.Garmin/ConnectIQ/Devices): id, screen,
#       shape, display, Connect IQ version and watch-face memory.
#   list-devices.py --supported [devices-dir]
#       Print supported-devices.json content: every watch-face device with Connect IQ
#       >= MIN_API_LEVEL. Keeps the simulatorTest picks of the existing file.
#   list-devices.py --matrix supported-devices.json
#       Print the GitHub Actions matrix: the simulatorTest watch of each screen size.
#   list-devices.py --readme supported-devices.json
#       Print the README "Supported watches" table (between the devices markers).
#   list-devices.py --faces
#       Print the faces (store apps) as a JSON list: every faces/<face>/monkey.jungle.
#   list-devices.py --changed-faces < changed-files.txt
#       Print the faces a change can affect, as a JSON list (CI tests only these on a PR).
#       A file in faces/<face>/ affects that face; any other file (shared code, scripts,
#       devices, CI) affects every face; Markdown files affect none. Never empty: when
#       nothing is affected it prints every face, so CI always tests something.
#   list-devices.py --package-parts
#       Print the release build matrix as JSON: {"face", "part"} with part "store" (.iq for
#       every watch + FR55 .prg) for every face, and "beta" (beta .iq) for every face
#       with a beta-app-id.txt. Each entry is built in its own parallel CI job.
import json
import os
import re
import sys

MIN_API_LEVEL = "3.2.0"
SUPPORTED_FILE = os.path.join(os.path.dirname(__file__), "..", "..", "supported-devices.json")
FACES_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "faces")


def faces():
    """Face folders (one Connect IQ store app each), sorted."""
    return sorted(f for f in os.listdir(FACES_DIR)
                  if os.path.isfile(os.path.join(FACES_DIR, f, "monkey.jungle")))


def changed_faces(paths):
    """Faces a change to these repository paths can affect (see --changed-faces)."""
    every = faces()
    hit = set()
    for path in (p.strip() for p in paths):
        if not path or path.endswith(".md"):
            continue
        parts = path.split("/")
        if len(parts) > 2 and parts[0] == "faces" and parts[1] in every:
            hit.add(parts[1])
        else:
            return every
    return sorted(hit) or every


def package_parts():
    """Release build matrix: one store build per face, one beta build per beta face."""
    parts = []
    for face in faces():
        parts.append({"face": face, "part": "store"})
        if os.path.isfile(os.path.join(FACES_DIR, face, "beta-app-id.txt")):
            parts.append({"face": face, "part": "beta"})
    return parts


def version_tuple(version):
    return tuple(int(part) for part in version.split("."))


def short_name(display_name):
    """'Forerunner® 55' -> 'Forerunner 55'; keeps the first name of 'A / B' lists."""
    name = display_name.split(" / ")[0]
    return re.sub(r"[®™]", "", name).strip()


def read_devices(devices_dir):
    rows = []
    for dev in sorted(os.listdir(devices_dir)):
        path = os.path.join(devices_dir, dev, "compiler.json")
        if not os.path.isfile(path):
            continue
        with open(path, encoding="utf-8") as fh:
            data = json.load(fh)
        res = data.get("resolution", {})
        versions = [p.get("connectIQVersion", "") for p in data.get("partNumbers", [])]
        watch_face = [t for t in data.get("appTypes", []) if t.get("type") == "watchFace"]
        rows.append({
            "id": dev,
            "name": data.get("displayName", ""),
            "width": res.get("width"),
            "height": res.get("height"),
            "shape": data.get("deviceFamily", "").split("-")[0],
            "display": data.get("displayType", ""),
            "bpp": data.get("bitsPerPixel"),
            "ciq": max(versions, key=version_tuple) if versions else "0.0.0",
            "watchFace": bool(watch_face),
            "memory": watch_face[0].get("memoryLimit") if watch_face else None,
        })
    return rows


def supported(rows, previous):
    tested = {d["id"] for d in previous.get("devices", []) if d.get("simulatorTest")}
    devices = []
    for r in rows:
        if not r["watchFace"] or version_tuple(r["ciq"]) < version_tuple(MIN_API_LEVEL):
            continue
        devices.append({
            "id": r["id"], "name": r["name"], "width": r["width"], "height": r["height"],
            "shape": r["shape"], "display": r["display"], "bpp": r["bpp"], "ciq": r["ciq"],
            "simulatorTest": r["id"] in tested,
        })
    devices.sort(key=lambda d: (d["width"], d["height"], d["id"]))
    return {
        "_comment": previous.get("_comment", ""),
        "minApiLevel": MIN_API_LEVEL,
        "devices": devices,
    }


def matrix(supported_json):
    return [
        {"id": d["id"], "name": short_name(d["name"]),
         "screen": "{}x{} {}".format(d["width"], d["height"], d["shape"])}
        for d in supported_json["devices"] if d.get("simulatorTest")
    ]


def readme_table(supported_json):
    """Markdown table: one row per screen size and shape, with every watch and its id."""
    groups = {}
    for d in supported_json["devices"]:
        key = (min(d["width"], d["height"]), d["width"], d["height"], d["shape"])
        groups.setdefault(key, []).append(d)
    lines = [
        "| Screen | Shape | Display | Watches (Connect IQ id) |",
        "|---|---|---|---|",
    ]
    for key in sorted(groups):
        devices = sorted(groups[key], key=lambda d: short_name(d["name"]).lower())
        displays = sorted({d["display"].upper() for d in devices})
        watches = ", ".join(
            "{}{} `{}`".format(short_name(d["name"]), " (CI test)" if d["simulatorTest"] else "",
                               d["id"])
            for d in devices)
        lines.append("| {}x{} | {} | {} | {} |".format(
            key[1], key[2], key[3], "/".join(displays), watches))
    return "\n".join(lines)


def main():
    flags = [a for a in sys.argv[1:] if a.startswith("--")]
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    default_dir = os.path.expanduser("~/.Garmin/ConnectIQ/Devices")
    if "--readme" in flags:
        with open(args[0] if args else SUPPORTED_FILE, encoding="utf-8") as fh:
            print(readme_table(json.load(fh)))
        return
    if "--faces" in flags:
        print(json.dumps(faces()))
        return
    if "--changed-faces" in flags:
        print(json.dumps(changed_faces(sys.stdin.read().splitlines())))
        return
    if "--package-parts" in flags:
        print(json.dumps(package_parts()))
        return
    if "--matrix" in flags:
        with open(args[0] if args else SUPPORTED_FILE, encoding="utf-8") as fh:
            print(json.dumps(matrix(json.load(fh)), ensure_ascii=False))
        return
    rows = read_devices(args[0] if args else default_dir)
    if "--supported" in flags:
        previous = {}
        if os.path.isfile(SUPPORTED_FILE):
            with open(SUPPORTED_FILE, encoding="utf-8") as fh:
                previous = json.load(fh)
        print(json.dumps(supported(rows, previous), indent=2, ensure_ascii=False))
        return
    for r in rows:
        print("{id:24} {width}x{height:<4} {shape:12} {display:7} bpp={bpp} wf={watchFace} "
              "ciq={ciq} mem={memory} {name}".format(**r))


if __name__ == "__main__":
    main()
