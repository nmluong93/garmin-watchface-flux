"""
Offline port of the Minimal face layout (faces/minimal/source/MinimalLayout.mc) checked on
every supported screen with the real generated fonts: nothing off screen, nothing overlapping,
every value inside its pill cell. The simulator tests (MinimalLayoutTest.mc) check the same on
one watch per screen size in CI; this runs on every watch in a second, without the SDK.
"""
import json
import math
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


def _width(font, text):
    return sum(font[0][c] for c in text)


def _fit(font, text, max_w):
    """MinimalStatsPill.fitText: cut the text until it fits."""
    while len(text) > 1 and _width(font, text) > max_w:
        text = text[:-1]
    return text


# Every caption FieldFormatter.getFieldLabel can return.
_FORMATTER = open(os.path.join(ROOT, "source", "data", "FieldFormatter.mc"),
                  encoding="utf-8").read()
LABELS = re.findall(r'return "([A-Z0-9 ]+)";',
                    re.search(r"function getFieldLabel.*?\n    }", _FORMATTER, re.S).group(0))


def _ticks(w, h, size, sub, short_bottom):
    """The 60 tick segments of MinimalTickRing as (x1, y1, x2, y2, half pen width)."""
    cx, cy = w // 2, h // 2
    outer = size // 2 - _scale(size, C["TICK_MARGIN"])
    thin, thick = max(1, _scale(size, 1)), max(2, _scale(size, 3))
    out = []
    for i in range(60):
        quarter, hour = i % 15 == 0, i % 5 == 0
        length = _scale(size, C["TICK_QUARTER"] if quarter else C["TICK_HOUR"] if hour
                        else C["TICK_MINOR"])
        if i == 30 and short_bottom:
            length = _scale(size, C["TICK_HOUR"])
        a = i * math.pi / 30
        x1, y1 = cx + int(outer * math.sin(a)), cy - int(outer * math.cos(a))
        if sub and sub[0] <= x1 <= sub[0] + sub[2] and sub[1] <= y1 <= sub[1] + sub[3]:
            continue
        x2 = cx + int((outer - length) * math.sin(a))
        y2 = cy - int((outer - length) * math.cos(a))
        out.append((x1, y1, x2, y2, (thick if hour else thin) / 2))
    return out


def _touches(box, tick):
    x, y, bw, bh = box
    x1, y1, x2, y2, half = tick
    for k in range(21):
        px, py = x1 + (x2 - x1) * k / 20, y1 + (y2 - y1) * k / 20
        if x - half < px < x + bw + half and y - half < py < y + bh + half:
            return True
    return False


def _layout(d):
    """Every box of the Minimal face on device d, with every option at its widest."""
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
    # Captions are cut to MinimalLayout.getCaptionMaxWidth; the design's never are.
    def clear_half(y, font):   # MinimalLayout.getClearHalfWidth
        r = size // 2 - _scale(size, C["TICK_MARGIN"]) - _scale(size, C["TICK_MINOR"]) - 2
        dy = abs(y - h // 2) + font[1] // 2
        return int(math.sqrt(r * r - dy * dy)) if r * r > dy * dy else 0
    mid_w = 2 * _scale(size, C["CELL_X"] - C["DIVIDER_X"] - C["ICON_GAP"])
    cap_w = min(2 * (clear_half(row(C["ROW_LABEL"]), label) - _scale(size, C["CELL_X"])), mid_w)
    item_w = lambda y: min(2 * clear_half(y, small), 2 * _scale(size, C["ITEM_HALF_W"]))
    for caption, room in (("HR", cap_w), ("STEPS", mid_w), ("BATT", cap_w)):
        assert _fit(label, caption, room) == caption, f"{caption} cut on {d['id']}"
    widest = max(LABELS, key=lambda t: _width(label, t))
    boxes = {
        "time": _box(time, cx, row(C["ROW_TIME"]), "20:08"),
        "hrLabel": _box(label, sx(-C["CELL_X"]), row(C["ROW_LABEL"]), _fit(label, widest, cap_w)),
        "stepsLabel": _box(label, cx, row(C["ROW_LABEL"]), _fit(label, widest, mid_w)),
        "battLabel": _box(label, sx(C["CELL_X"]), row(C["ROW_LABEL"]), _fit(label, widest, cap_w)),
        "dotL": _box(label, sx(-C["DIVIDER_X"]), row(C["ROW_LABEL"]), "·"),
        "dotR": _box(label, sx(C["DIVIDER_X"]), row(C["ROW_LABEL"]), "·"),
    }
    hw, hh = _scale(size, C["PILL_HALF_W"]), _scale(size, C["PILL_HALF_H"])
    py = row(C["ROW_PILL"])
    boxes["pill"] = (cx - hw - 1, py - hh - 1, 2 * hw + 2, 2 * hh + 2)
    if sub is None:
        boxes["date"] = _box(small, cx, cy + _scale(size, C["ROW_DATE"]), "WEDNESDAY 30")
    # Seconds clip (MinimalLayout.getSecondsClip).
    sw, sh = _width(label, "88") + 2, label[1]
    if sub:   # under the day and date lines in the sub-display
        half = small[1] // 2 + 1
        sub_x, sub_y = sub[0] + sub[2] // 2, sub[1] + sub[3] // 2
        day = _box(small, sub_x, sub_y - half, "WED")
        date = _box(small, sub_x, sub_y + half, "30")
        secx, secy = sub_x, sub_y + half + small[1] // 2 + label[1] // 2 + 1
    else:
        secx, secy = cx, row(C["ROW_TIME"]) + _scale(size, C["SECONDS_DY"])
    seconds = (secx - sw // 2, secy - sh // 2, sw, sh)
    if sub:
        for b in (day, date, seconds):   # inside the round sub-display, no overlap
            assert _inside(b, sub), (b, sub)
            r = sub[2] / 2
            for px, py in ((b[0], b[1]), (b[0] + b[2], b[1]), (b[0], b[1] + b[3]),
                           (b[0] + b[2], b[1] + b[3])):
                assert (px - sub_x) ** 2 + (py - sub_y) ** 2 <= (r + 2) ** 2, (b, sub)
        assert not _overlap(day, date) and not _overlap(date, seconds)
    else:
        boxes["seconds"] = seconds
    # Weather and field 4: icon + text, at most 2 * ITEM_HALF_W wide (MinimalIconText).
    icon = C["ICON_W"] * max(1, (size + DESIGN // 2) // DESIGN)
    if sub:
        wx = sub[0] - _scale(size, C["SUBSCREEN_GAP"]) - _scale(size, C["ITEM_HALF_W"])
        wy = sub[1] + sub[3] // 2
    else:
        wx, wy = cx, cy + _scale(size, C["ROW_WEATHER"])
    weather_w = min(item_w(wy), icon + _scale(size, C["ICON_GAP"]) + _width(small, "-12°C"))
    assert weather_w > icon + _width(small, "-12°C"), "the temperature is cut"
    boxes["weather"] = (wx - weather_w // 2, wy - small[1] // 2, weather_w, small[1])
    f4y = row(C["ROW_FIELD4"])
    f4w = item_w(f4y)   # widest field 4 text, cut to fit
    assert f4w >= icon + _width(small, "6.8k"), "field 4 too narrow"
    boxes["field4"] = (cx - f4w // 2, f4y - small[1] // 2, f4w, small[1])
    return w, h, size, sub, small, boxes, (cx, py, hw, hh)


@pytest.mark.parametrize("d", DEVICES, ids=lambda d: d["id"])
def test_minimal_layout_fits(d):
    w, h, size, sub, small, boxes, (cx, py, hw, hh) = _layout(d)
    round_ = d["shape"] == "round"
    for name, b in boxes.items():
        assert _on_screen(b, w, h, round_), f"{name} off screen: {b}"
        if sub:
            assert (b[0] + b[2] <= sub[0] or b[0] >= sub[0] + sub[2]
                    or b[1] + b[3] <= sub[1] or b[1] >= sub[1] + sub[3]), f"{name} under sub"
    names = list(boxes)
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            assert not _overlap(boxes[a], boxes[b]), f"{a} overlaps {b}"
    # The ticks: no box touches a tick (the ring is drawn on every screen shape). The
    # 6 o'clock tick is short when field 4 is shown.
    for short_bottom in (False, True):
        for tick in _ticks(w, h, size, sub, short_bottom):
            for name, b in boxes.items():
                if name == "field4" and not short_bottom:
                    continue
                assert not _touches(b, tick), f"{name} touches the tick at {tick[:2]}"
    # Values inside their cells (MinimalLayout.getCellClip).
    sx = lambda v: cx + _scale(size, v)
    pen = max(1, _scale(size, C["PILL_PEN"]))
    def cell(l, r):
        return (sx(l) + pen, py - hh + pen, sx(r) - sx(l) - 2 * pen, 2 * (hh - pen))
    end = hw - hh // 2
    assert _inside(_box(small, sx(-C["CELL_X"]), py, "188"), cell(-C["PILL_HALF_W"], -C["DIVIDER_X"]))
    assert _inside(_box(small, cx, py, "8.8k"), cell(-C["DIVIDER_X"], C["DIVIDER_X"]))
    assert _inside(_box(small, sx(C["CELL_X"]), py, "100%"), cell(C["DIVIDER_X"], C["PILL_HALF_W"]))
    assert end > _scale(size, C["DIVIDER_X"])
