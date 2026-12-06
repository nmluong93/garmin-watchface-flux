"""
Offline port of the Minimal face layout (faces/minimal/source/MinimalLayout.mc) checked on
every supported screen with the real generated fonts: nothing off screen, nothing overlapping,
every value inside its pill cell. The simulator tests (MinimalLayoutTest.mc) check the same on
one watch per screen size in CI; this runs on every watch in a second, without the SDK.
"""
import json
import os
import re

import pytest

from mc_paths import ROOT, face_dir

LAYOUT = os.path.join(face_dir("minimal"), "source", "MinimalLayout.mc")
DESIGN = 208
# Instinct-style sub-display boxes [x, y, w, h] (WatchUi.getSubscreen in the simulator).
SUBSCREENS = {"instinct2": (113, 1, 62, 62), "instinct2s": (99, 1, 62, 62),
              "instinct2x": (113, 1, 62, 62), "instinctcrossover": (113, 1, 62, 62),
              "descentg1": (113, 1, 62, 62), "instinct3solar45mm": (113, 1, 62, 62),
              "instincte45mm": (113, 1, 62, 62), "instincte40mm": (103, 1, 62, 62)}


def _consts():
    src = open(LAYOUT, encoding="utf-8").read()
    return {k: int(v) for k, v in re.findall(r"static const (\w+)\s*=\s*(-?\d+);", src)}


C = _consts()


def _scale(size, v):
    q = abs(v) * size // DESIGN
    return q if v >= 0 else -q


def _font(folder, name):
    chars, lh = {}, 0
    for line in open(os.path.join(folder, name + ".fnt"), encoding="utf-8"):
        if line.startswith("common"):
            lh = int(re.search(r"lineHeight=(\d+)", line).group(1))
        if line.startswith("char "):
            kv = dict(re.findall(r"(\w+)=(-?\d+)", line))
            chars[chr(int(kv["id"]))] = int(kv["xadvance"])
    return chars, lh


def _box(font, x, y, text):
    chars, lh = font
    w = sum(chars[c] for c in text)
    return (x - w // 2, y - lh // 2, w, lh)


def _overlap(a, b):
    return a[0] < b[0] + b[2] and b[0] < a[0] + a[2] and a[1] < b[1] + b[3] and b[1] < a[1] + a[3]


def _inside(a, b):
    return a[0] >= b[0] and a[1] >= b[1] and a[0] + a[2] <= b[0] + b[2] \
        and a[1] + a[3] <= b[1] + b[3]


def _on_screen(b, w, h, round_):
    x, y, bw, bh = b
    if x < 0 or y < 0 or x + bw > w or y + bh > h:
        return False
    if not round_:
        return True
    cx, cy, r = w // 2, h // 2, min(w, h) // 2
    return all((px - cx) ** 2 + (py - cy) ** 2 <= r * r
               for px, py in ((x, y), (x + bw, y), (x, y + bh), (x + bw, y + bh)))


DEVICES = json.load(open(os.path.join(ROOT, "supported-devices.json"), encoding="utf-8"))["devices"]


@pytest.mark.parametrize("d", DEVICES, ids=lambda d: d["id"])
def test_minimal_layout_fits(d):
    w, h = d["width"], d["height"]
    size = min(w, h)
    folder = os.path.join(face_dir("minimal"), "resources-fonts",
                          f"s{size}" + ("m" if d["bpp"] == 1 else ""))
    time, small, label = (_font(folder, n) for n in ("minimaltime", "minimalsmall", "minimallabel"))
    sub = SUBSCREENS.get(d["id"]) if d["shape"] == "semioctagon" else None
    cx, cy = w // 2, h // 2
    shift = 0
    if sub:
        time_top = cy + _scale(size, C["ROW_TIME"]) - time[1] // 2
        shift = max(0, sub[1] + sub[3] + _scale(size, C["SUBSCREEN_GAP"]) - time_top)
    stats_shift = max(0, shift - _scale(size, C["STATS_SLACK"]))
    row = lambda r: cy + _scale(size, r) + (shift if r == C["ROW_TIME"] else stats_shift)
    sx = lambda v: cx + _scale(size, v)
    boxes = {
        "time": _box(time, cx, row(C["ROW_TIME"]), "20:08"),
        "hrLabel": _box(label, sx(-C["CELL_X"]), row(C["ROW_LABEL"]), "HR"),
        "stepsLabel": _box(label, cx, row(C["ROW_LABEL"]), "STEPS"),
        "battLabel": _box(label, sx(C["CELL_X"]), row(C["ROW_LABEL"]), "BATT"),
        "dotL": _box(label, sx(-C["DIVIDER_X"]), row(C["ROW_LABEL"]), "·"),
        "dotR": _box(label, sx(C["DIVIDER_X"]), row(C["ROW_LABEL"]), "·"),
    }
    hw, hh = _scale(size, C["PILL_HALF_W"]), _scale(size, C["PILL_HALF_H"])
    py = row(C["ROW_PILL"])
    boxes["pill"] = (cx - hw - 1, py - hh - 1, 2 * hw + 2, 2 * hh + 2)
    if sub is None:
        boxes["date"] = _box(small, cx, cy + _scale(size, C["ROW_DATE"]), "WEDNESDAY 30")
    round_ = d["shape"] == "round"
    ringed = d["shape"] != "rectangle"   # ticks run on a circle on round and Instinct screens
    for name, b in boxes.items():
        assert _on_screen(b, w, h, round_), f"{name} off screen: {b}"
        if sub:
            assert (b[0] + b[2] <= sub[0] or b[0] >= sub[0] + sub[2]
                    or b[1] + b[3] <= sub[1] or b[1] >= sub[1] + sub[3]), f"{name} under sub"
    names = list(boxes)
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            assert not _overlap(boxes[a], boxes[b]), f"{a} overlaps {b}"
    # The ticks: nothing reaches into the tick ring.
    inner = size // 2 - _scale(size, C["TICK_MARGIN"]) - _scale(size, C["TICK_QUARTER"])
    if ringed:
        for name, (x, y, bw, bh) in boxes.items():
            for px, py2 in ((x, y), (x + bw, y), (x, y + bh), (x + bw, y + bh)):
                dist = ((px - cx) ** 2 + (py2 - cy) ** 2) ** 0.5
                assert dist < inner + _scale(size, C["TICK_QUARTER"] - C["TICK_MINOR"]), \
                    f"{name} touches the ticks"
    # Values inside their cells.
    pen = max(1, _scale(size, C["PILL_PEN"]))
    def cell(l, r):
        return (sx(l) + pen, py - hh + pen, sx(r) - sx(l) - 2 * pen, 2 * (hh - pen))
    assert _inside(_box(small, sx(-C["CELL_X"]), py, "188"), cell(-C["PILL_HALF_W"], -C["DIVIDER_X"]))
    assert _inside(_box(small, cx, py, "8.8k"), cell(-C["DIVIDER_X"], C["DIVIDER_X"]))
    assert _inside(_box(small, sx(C["CELL_X"]), py, "100%"), cell(C["DIVIDER_X"], C["PILL_HALF_W"]))
