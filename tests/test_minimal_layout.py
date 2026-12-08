"""
Offline port of the Minimal face layout ("Heart focus", faces/minimal/source/MinimalLayout.mc)
checked on every supported screen with the real generated fonts: nothing off screen, nothing
overlapping, no text on a tick, every value inside its region. The simulator tests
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


def _ticks(w, h, size, sub, short_bottom):
    """The 12 tick segments of MinimalTickRing as (x1, y1, x2, y2, half pen width)."""
    cx, cy = w // 2, h // 2
    outer = size // 2 - _scale(size, C["TICK_MARGIN"])
    pen = max(2, _scale(size, C["TICK_PEN"]))
    out = []
    for i in range(12):
        length = _scale(size, C["TICK_QUARTER"] if i % 3 == 0 else C["TICK_HOUR"])
        if i == 6 and short_bottom:
            length = _scale(size, C["TICK_HOUR"])
        a = i * math.pi / 6
        x1, y1 = cx + int(outer * math.sin(a)), cy - int(outer * math.cos(a))
        if sub and sub[0] <= x1 <= sub[0] + sub[2] and sub[1] <= y1 <= sub[1] + sub[3]:
            continue
        x2 = cx + int((outer - length) * math.sin(a))
        y2 = cy - int((outer - length) * math.cos(a))
        out.append((x1, y1, x2, y2, pen / 2))
    return out


def _touches(box, tick):
    x, y, bw, bh = box
    x1, y1, x2, y2, half = tick
    for k in range(21):
        px, py = x1 + (x2 - x1) * k / 20, y1 + (y2 - y1) * k / 20
        if x - half < px < x + bw + half and y - half < py < y + bh + half:
            return True
    return False


def _fonts(d):
    size = min(d["width"], d["height"])
    folder = os.path.join(face_dir("minimal"), "resources-fonts",
                          f"s{size}" + ("m" if d["bpp"] == 1 else ""))
    return tuple(_font(folder, n) for n in ("minimaltime", "minimalsmall", "minimalhero"))


def _layout(d):
    """Every box of the Minimal face on device d, with every option at its widest, plus
    the date with full day names (seconds off) checked on its own."""
    w, h = d["width"], d["height"]
    size = min(w, h)
    time, small, hero = _fonts(d)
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
        r = size // 2 - _scale(size, C["TICK_MARGIN"]) - 2
        dy = abs(y - h // 2) + font[1] // 2
        return int(math.sqrt(r * r - dy * dy)) if r * r > dy * dy else 0
    item_w = lambda y: min(2 * clear_half(y, small), 2 * _scale(size, C["ITEM_HALF_W"]))
    icon = C["ICON_W"] * max(1, (size + DESIGN // 2) // DESIGN)

    boxes = {"time": _box(time, cx, row(C["ROW_TIME"]), "20:08")}
    # Field 1: hero clip (MinimalLayout.getHeroClip) = value + zone bar.
    hw = _scale(size, C["HERO_HALF_W"])
    hy, zy = row(C["ROW_HERO"]), row(C["ROW_ZONES"])
    zh = max(2, _scale(size, C["ZONE_H_ACTIVE"]))
    top = hy - hero[1] // 2
    boxes["hero"] = (cx - hw, top, 2 * hw, zy + zh // 2 + 1 - top)
    # Fields 2 and 3 (MinimalLayout.getStatClip).
    shw = _scale(size, C["STAT_HALF_W"])
    for name, x in (("stat2", sx(-C["STATS_X"])), ("stat3", sx(C["STATS_X"]))):
        boxes[name] = (x - shw, row(C["ROW_STATS"]) - small[1] // 2, 2 * shw, small[1])
    # Date and seconds (MinimalLayout.getSecondsClip).
    sw, sh = _width(small, "88") + 2, small[1]
    full_date = None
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
        boxes["date"] = _box(small, cx, dy, "WED 30")          # seconds on: short day
        boxes["seconds"] = (sx(C["SECONDS_X"]) - sw // 2, dy - sh // 2, sw, sh)
        full_date = _box(small, cx, dy, "WEDNESDAY 30")         # seconds off
    # Weather and field 4: icon + text, at most 2 * ITEM_HALF_W wide (MinimalIconText).
    if sub:   # two lines left of the sub-display (MinimalLayout._besideSubscreen)
        wx = sub[0] - _scale(size, C["SUBSCREEN_GAP"]) - _scale(size, C["ITEM_HALF_W"])
        wy = sub[1] + sub[3] // 2 - (small[1] // 2 + 1)
        f4x, f4y = wx, sub[1] + sub[3] // 2 + (small[1] // 2 + 1)
    else:
        wx, wy = cx, cy + _scale(size, C["ROW_WEATHER"])
        f4x, f4y = cx, row(C["ROW_FIELD4"])
    weather_w = min(item_w(wy), icon + _scale(size, C["ICON_GAP"]) + _width(small, "-12°C"))
    assert weather_w > icon + _width(small, "-12°C"), "the temperature is cut"
    boxes["weather"] = (wx - weather_w // 2, wy - small[1] // 2, weather_w, small[1])
    f4w = item_w(f4y)   # widest field 4 text, cut to fit
    assert f4w >= icon + _width(small, "6.8k"), f"field 4 too narrow on {d['id']}"
    boxes["field4"] = (f4x - f4w // 2, f4y - small[1] // 2, f4w, small[1])
    return w, h, size, sub, boxes, full_date


@pytest.mark.parametrize("d", DEVICES, ids=lambda d: d["id"])
def test_minimal_layout_fits(d):
    w, h, size, sub, boxes, full_date = _layout(d)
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
    if full_date:   # seconds off: the full day name replaces the short date and seconds
        assert _on_screen(full_date, w, h, round_), f"full date off screen: {full_date}"
        for name in ("time", "weather"):
            assert not _overlap(full_date, boxes[name]), f"full date overlaps {name}"
    # The ticks: no box touches a tick. The 6 o'clock tick is short when field 4 is shown.
    for short_bottom in (False, True):
        for tick in _ticks(w, h, size, sub, short_bottom):
            for name, b in list(boxes.items()) + [("full date", full_date)]:
                if b is None or (name == "field4" and not short_bottom):
                    continue
                assert not _touches(b, tick), f"{name} touches the tick at {tick[:2]}"


@pytest.mark.parametrize("d", DEVICES, ids=lambda d: d["id"])
def test_minimal_values_fit_their_regions(d):
    """Field 1 in the hero font with its icon, the zone bar, and fields 2 and 3 with their
    icons fit their regions uncut (widest values of the design)."""
    size = min(d["width"], d["height"])
    _, small, hero = _fonts(d)
    icon = C["ICON_W"] * max(1, (size + DESIGN // 2) // DESIGN)
    room = 2 * _scale(size, C["HERO_HALF_W"]) - icon - _scale(size, C["HERO_GAP"])
    for text in ("188", "8.8k", "100%"):
        assert _width(hero, text) <= room, f"{text} needs the small font on {d['id']}"
    step = _scale(size, C["ZONE_W"]) + _scale(size, C["ZONE_GAP"])
    assert 5 * step - _scale(size, C["ZONE_GAP"]) <= 2 * _scale(size, C["HERO_HALF_W"])
    stat = 2 * _scale(size, C["STAT_HALF_W"]) - icon - _scale(size, C["ICON_GAP"])
    for text in ("188", "8.8k", "100%"):
        assert _fit(small, text, stat) == text, f"{text} cut in a stat on {d['id']}"
