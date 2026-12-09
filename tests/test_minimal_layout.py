"""
Offline port of the Minimal face layout ("Zone arcs", faces/minimal/source/MinimalLayout.mc
and MinimalGauges.mc) checked on every supported screen with the real generated fonts:
nothing off screen, nothing overlapping, no text, icon or live heart rate region on an edge
gauge or its heart rate dot, every value inside its region. The simulator tests
(MinimalLayoutTest.mc) check the same on one watch per screen size in CI; this runs on every
watch in a second, without the SDK.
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
    """MinimalIconText.fitText: cut the text until it fits."""
    while len(text) > 1 and _width(font, text) > max_w:
        text = text[:-1]
    return text


def _gauges(w, h, size):
    """Points covered by the two edge gauges (MinimalGauges): the arc band at its pen width,
    and every place the heart rate dot can be (MARKER_INSET_DEG..span-inset), as a list of
    (x, y, radius) discs."""
    cx, cy = w // 2, h // 2
    r = size // 2 - _scale(size, C["ARC_MARGIN"])
    pen = max(3, _scale(size, C["ARC_PEN"]))
    marker = _scale(size, C["MARKER_R"])
    discs = []
    for a, b in ((C["LEFT_ARC_FROM"], C["LEFT_ARC_TO"]), (C["RIGHT_ARC_FROM"], C["RIGHT_ARC_TO"])):
        steps = (b - a) * 4
        for k in range(steps + 1):
            t = math.radians(a + (b - a) * k / steps)
            discs.append((cx + r * math.sin(t), cy - r * math.cos(t), pen / 2 + 1))
        inset = C["MARKER_INSET_DEG"]
        for pos in range(0, 101):
            # MinimalGauges: along = inset + (span - 2 inset) * pos / 100 (integer degrees)
            along = inset + (b - a - 2 * inset) * pos // 100
            for deg in (a + along, b - along):
                t = math.radians(deg)
                discs.append((cx + int(r * math.sin(t)), cy - int(r * math.cos(t)), marker + 1))
    return r, pen, marker, discs


def _hits(box, disc):
    x, y, bw, bh = box
    px, py, rad = disc
    nx, ny = min(max(px, x), x + bw), min(max(py, y), y + bh)
    return (px - nx) ** 2 + (py - ny) ** 2 < rad * rad


def _fonts(d):
    size = min(d["width"], d["height"])
    folder = os.path.join(face_dir("minimal"), "resources-fonts",
                          f"s{size}" + ("m" if d["bpp"] == 1 else ""))
    return tuple(_font(folder, n) for n in ("minimaltime", "minimalsmall", "minimalvalue"))


def _icon_scale(size):
    return max(1, (size + DESIGN // 2) // DESIGN)


def _icon_box(size, x, y):
    """Extent of DrawUtils.drawIcon at (x, y): about 14 x 11 design pixels times its zoom."""
    k = _icon_scale(size)
    return (x - 7 * k, y - 5 * k, 14 * k, 11 * k)


def _layout(d):
    """Every box of the Minimal face on device d, with every option on and at its widest
    (the regions the face may draw in: clips, and the widest weather and field 4)."""
    w, h = d["width"], d["height"]
    size = min(w, h)
    time, small, value = _fonts(d)
    sub = SUBSCREENS.get(d["id"]) if d["shape"] == "semioctagon" else None
    cx, cy = w // 2, h // 2
    shift = 0
    if sub:
        time_top = cy + _scale(size, C["ROW_TIME"]) - time[1] // 2
        shift = max(0, sub[1] + sub[3] + _scale(size, C["SUBSCREEN_GAP"]) - time_top)
    stats_shift = max(0, shift - _scale(size, C["STATS_SLACK"]))
    row = lambda r: cy + _scale(size, r) + (shift if r == C["ROW_TIME"] else stats_shift)
    sx = lambda v: cx + _scale(size, v)

    def clear_half(y, font):   # MinimalLayout.getClearHalfWidth
        r = size // 2 - 2
        dy = abs(y - h // 2) + font[1] // 2
        return int(math.sqrt(r * r - dy * dy)) if r * r > dy * dy else 0
    item_w = lambda y: min(2 * clear_half(y, small), 2 * _scale(size, C["ITEM_HALF_W"]))
    icon = C["ICON_W"] * _icon_scale(size)

    boxes = {"time": _box(time, cx, row(C["ROW_TIME"]), "20:08")}
    # Fields 1 and 2: icon over the value (MinimalLayout.getSideValueClip).
    shw = _scale(size, C["SIDE_HALF_W"])
    for name, x in (("field1", sx(-C["SIDE_X"])), ("field2", sx(C["SIDE_X"]))):
        boxes[name + " icon"] = _icon_box(size, x, row(C["ROW_SIDE_ICON"]))
        boxes[name] = (x - shw, row(C["ROW_SIDE_VALUE"]) - value[1] // 2, 2 * shw, value[1])
    # Field 3 (MinimalLayout.getStatClip).
    thw = _scale(size, C["STAT_HALF_W"])
    boxes["field3"] = (cx - thw, row(C["ROW_STAT"]) - small[1] // 2, 2 * thw, small[1])
    # Date and seconds (MinimalLayout.getSecondsClip).
    sw, sh = _width(small, "88") + 2, small[1]
    if sub:   # day, date and seconds lines in the sub-display
        step = small[1] + 1
        sub_x, sub_y = sub[0] + sub[2] // 2, sub[1] + sub[3] // 2
        lines = [_box(small, sub_x, sub_y - step, "WED"), _box(small, sub_x, sub_y, "30"),
                 (sub_x - sw // 2, sub_y + step - sh // 2, sw, sh)]
        for b in lines:   # inside the round sub-display, no overlap
            assert _inside(b, sub), (d["id"], b, sub)
            r = sub[2] / 2
            for px, py in ((b[0], b[1]), (b[0] + b[2], b[1]), (b[0], b[1] + b[3]),
                           (b[0] + b[2], b[1] + b[3])):
                assert (px - sub_x) ** 2 + (py - sub_y) ** 2 <= (r + 2) ** 2, (d["id"], b, sub)
        assert not _overlap(lines[0], lines[1]) and not _overlap(lines[1], lines[2])
    else:
        dy = cy + _scale(size, C["ROW_DATE"])
        boxes["date"] = _box(small, cx, dy, "WED 30")
        boxes["seconds"] = (sx(C["SECONDS_X"]) - sw // 2, dy - sh // 2, sw, sh)
    # Weather and field 4: icon + text (MinimalIconText), at their widest.
    if sub:   # two lines left of the sub-display (MinimalLayout._besideSubscreen)
        wx = sub[0] - _scale(size, C["SUBSCREEN_GAP"]) - _scale(size, C["ITEM_HALF_W"])
        wy = sub[1] + sub[3] // 2 - (small[1] // 2 + 1)
        f4x, f4y = wx, sub[1] + sub[3] // 2 + (small[1] // 2 + 1)
        f4w = item_w(f4y)
    else:
        wx, wy = cx, cy + _scale(size, C["ROW_WEATHER"])
        f4x, f4y = cx, row(C["ROW_FIELD4"])
        f4w = min(item_w(f4y), 2 * _scale(size, C["FIELD4_HALF_W"]))   # getField4MaxWidth
    weather_w = min(item_w(wy), icon + _scale(size, C["ICON_GAP"]) + _width(small, "-12°C"))
    assert weather_w > icon + _width(small, "-12°C"), "the temperature is cut"
    boxes["weather"] = (wx - weather_w // 2, wy - small[1] // 2, weather_w, small[1])
    for text in ("6.8k", "06:12", "100%"):   # common field 4 values show uncut
        assert f4w >= icon + _scale(size, C["ICON_GAP"]) + _width(small, text), \
            f"field 4 cuts {text} on {d['id']}"
    boxes["field4"] = (f4x - f4w // 2, f4y - small[1] // 2, f4w, small[1])
    return w, h, size, sub, boxes


@pytest.mark.parametrize("d", DEVICES, ids=lambda d: d["id"])
def test_minimal_layout_fits(d):
    w, h, size, sub, boxes = _layout(d)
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


@pytest.mark.parametrize("d", DEVICES, ids=lambda d: d["id"])
def test_minimal_gauges_clear_of_everything(d):
    """No text, icon or clip region touches an edge gauge or any place of its heart rate
    dot (a live heart rate clip there would erase the gauge every second), and the gauges
    stay on the screen and off the sub-display."""
    w, h, size, sub, boxes = _layout(d)
    r, pen, marker, discs = _gauges(w, h, size)
    assert r + pen / 2 <= size / 2, "gauge outside the screen"
    assert pen >= 3 and marker > pen / 2
    for name, b in boxes.items():
        for disc in discs:
            assert not _hits(b, disc), f"{name} {b} touches the gauge at {disc[:2]}"
    if sub:
        for disc in discs:
            assert not _hits(sub, disc), f"gauge under the sub-display at {disc[:2]}"


@pytest.mark.parametrize("d", DEVICES, ids=lambda d: d["id"])
def test_minimal_values_fit_their_regions(d):
    """Fields 1 and 2 in the value font and field 3 with its icon fit their regions uncut
    (widest values of the design)."""
    size = min(d["width"], d["height"])
    _, small, value = _fonts(d)
    icon = C["ICON_W"] * _icon_scale(size)
    side = 2 * _scale(size, C["SIDE_HALF_W"])
    for text in ("188", "8.8k", "100%", "12.3k"):
        assert _fit(value, text, side) == text, f"{text} cut in a side field on {d['id']}"
    stat = 2 * _scale(size, C["STAT_HALF_W"]) - icon - _scale(size, C["ICON_GAP"])
    for text in ("188", "8.8k", "100%"):
        assert _fit(small, text, stat) == text, f"{text} cut in field 3 on {d['id']}"


def test_gauge_angles_are_the_lower_corners():
    """Left gauge in the lower-left, right gauge in the lower-right, mirror images, and the
    five zone segments are whole degrees."""
    assert 180 < C["LEFT_ARC_FROM"] < C["LEFT_ARC_TO"] < 270
    assert 90 < C["RIGHT_ARC_FROM"] < C["RIGHT_ARC_TO"] < 180
    assert C["LEFT_ARC_FROM"] - 180 == 180 - C["RIGHT_ARC_TO"]
    assert C["LEFT_ARC_TO"] - 180 == 180 - C["RIGHT_ARC_FROM"]
    assert (C["LEFT_ARC_TO"] - C["LEFT_ARC_FROM"]) % 5 == 0
