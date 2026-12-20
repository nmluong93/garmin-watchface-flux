"""
Offline port of the Flux face layout (faces/flux/source: MetricsComponent, TimeComponent,
RingComponent, StaticLayer) checked on every supported screen with the real generated fonts:
nothing off screen, nothing overlapping, nothing under the Instinct sub-display, and on round
screens nothing touching the hairline minute ring. The simulator tests (LayoutTest.mc) check
the same on one watch per screen size in CI; this runs on every watch in a second, without
the SDK.
"""
import json
import math
import os
import re

import pytest

from mc_paths import ROOT, face_dir
from test_minimal_layout import SUBSCREENS, _font, _on_screen, _overlap, _scale

SRC = os.path.join(face_dir("flux"), "source")


def _consts(name):
    src = open(os.path.join(SRC, name + ".mc"), encoding="utf-8").read()
    return {k: int(v) for k, v in re.findall(r"static const (\w+)\s*=\s*(-?\d+);", src)}


M, T, R, S = (_consts(n) for n in
              ("MetricsComponent", "TimeComponent", "RingComponent", "StaticLayer"))
DEVICES = json.load(open(os.path.join(ROOT, "supported-devices.json"),
                         encoding="utf-8"))["devices"]
# Widest realistic texts per slot (LayoutTest.mc LayoutProbe).
FIELD, TEMP, DATE, CITY, TIME, GAUGE = "88.8k", "-88°F", "WED 30", "Ho Chi Min", "23:59", "188"
# A typical field 4 (location) for the ring check: the widest city name can graze the inner
# end of the 5 and 7 o'clock hour ticks, as it grazed the old hour ticks.
CITY_TYPICAL = "Garmin"


def _width(font, text):
    return sum(font[0][c] for c in text)


def _layout(d, city=CITY):
    """Every box [x, y, w, h] of the Flux face on device d, widest sample texts."""
    w, h = d["width"], d["height"]
    size = min(w, h)
    folder = os.path.join(face_dir("flux"), "resources-fonts",
                          f"s{size}" + ("m" if d["bpp"] == 1 else ""))
    time, small = _font(folder, "fluxtime"), _font(folder, "fluxsmall")
    sub = SUBSCREENS.get(d["id"]) if d["shape"] == "semioctagon" else None
    cx, cy = w // 2, h // 2
    icon = M["ICON_W"] * max(1, (size + 104) // 208)
    gap = _scale(size, M["TEXT_GAP"])

    def side(row, s, col, text):   # MetricsComponent.drawSideItem
        bw = icon + gap + _width(small, text)
        return (cx + s * _scale(size, col) - bw // 2, cy + _scale(size, row) - small[1] // 2,
                bw, small[1])

    def centred(font, row, text):
        tw = _width(font, text)
        return (cx - tw // 2, cy + _scale(size, row) - font[1] // 2, tw, font[1])

    sw, sh = _width(small, "88") + 4, small[1]   # TimeComponent.getSecondsClip
    sx, sy = cx + _scale(size, T["SECONDS_X"]), cy + _scale(size, T["SECONDS_Y"])
    hw = _width(small, GAUGE) + 2               # MetricsComponent.getHeartRateClip
    hx, hy = cx - _scale(size, M["COL_X"]), cy + _scale(size, M["ROW_LOWER"])
    boxes = {
        "time": centred(time, 0, TIME),
        "battery": side(M["ROW_TOP"], 0, 0, "100"),
        "field1": side(M["ROW_UPPER1"], -1, M["COL_UPPER1"], FIELD),
        "temperature": side(M["ROW_UPPER2"], -1, M["COL_UPPER2"], TEMP),
        "date": centred(small, M["ROW_DATE"], DATE),
        "seconds": (sx - sw // 2, sy - sh // 2, sw, sh),
        "heartRate": (hx - hw // 2, hy - small[1] // 2, hw, small[1]),
        "heartRateRight": (w - hx - (hw - hw // 2), hy - small[1] // 2, hw, small[1]),
        "field4": side(M["ROW_BOTTOM"], 0, 0, city),
    }
    if sub is None:
        boxes["field2"] = side(M["ROW_UPPER1"], 1, M["COL_UPPER1"], FIELD)
        boxes["field3"] = side(M["ROW_UPPER2"], 1, M["COL_UPPER2"], FIELD)
    gr = _scale(size, R["GAUGE_RADIUS"]) + _scale(size, R["GAUGE_WIDTH"])
    gauges = {f"gauge{s}": (cx + s * _scale(size, M["COL_X"]) - gr, hy - gr, 2 * gr, 2 * gr)
              for s in (-1, 1)}
    return w, h, size, sub, boxes, gauges


@pytest.mark.parametrize("d", DEVICES, ids=lambda d: d["id"])
def test_flux_layout_fits(d):
    w, h, size, sub, boxes, gauges = _layout(d)
    round_ = d["shape"] == "round"
    for name, b in {**boxes, **gauges}.items():
        assert _on_screen(b, w, h, round_), f"{name} off screen: {b}"
        if sub and name != "time":   # the time is unchanged there (66 px design font)
            assert (b[0] + b[2] <= sub[0] or b[0] >= sub[0] + sub[2]
                    or b[1] + b[3] <= sub[1] or b[1] >= sub[1] + sub[3]), f"{name} under sub"
    names = list(boxes)
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            assert not _overlap(boxes[a], boxes[b]), f"{a} overlaps {b}"
    # The heart rate clip stays clear of the gauge icon next to it, in either gauge.
    hr = boxes["heartRate"]
    icon_x = w // 2 - _scale(size, M["COL_X"]) + _scale(size, M["GAUGE_ICON_X"])
    assert hr[0] + hr[2] <= icon_x, "heart rate clip reaches the gauge icon"
    hr_right = boxes["heartRateRight"]
    assert hr_right[0] >= w - icon_x, "right heart rate clip reaches the gauge icon"


@pytest.mark.parametrize("d", DEVICES, ids=lambda d: d["id"])
def test_flux_gauge_places_fit_a_text_field(d):
    """Fields 5 and 6 without a gauge (RingComponent.hasGauge) show as icon + text on
    COL_GAUGE_TEXT: on screen, clear of the sub-display and of every other row."""
    w, h, size, sub, boxes, _gauges = _layout(d)
    round_ = d["shape"] == "round"
    small = _font(os.path.join(face_dir("flux"), "resources-fonts",
                               f"s{size}" + ("m" if d["bpp"] == 1 else "")), "fluxsmall")
    icon = M["ICON_W"] * max(1, (size + 104) // 208)
    bw = icon + _scale(size, M["TEXT_GAP"]) + _width(small, FIELD)
    y = h // 2 + _scale(size, M["ROW_LOWER"]) - small[1] // 2
    others = {k: b for k, b in boxes.items() if not k.startswith("heartRate")}
    for s in (-1, 1):
        b = (w // 2 + s * _scale(size, M["COL_GAUGE_TEXT"]) - bw // 2, y, bw, small[1])
        assert _on_screen(b, w, h, round_), f"gauge {s} text off screen: {b}"
        for name, o in others.items():
            assert not _overlap(b, o), f"gauge {s} text overlaps {name}"


def _ticks(w, h, size):
    """The 60 tick segments of StaticLayer as (x1, y1, x2, y2, half pen width)."""
    cx, cy = w // 2, h // 2
    outer = size // 2 - _scale(size, S["RING_MARGIN"])
    minute, hour = max(2, _scale(size, S["TICK_MINUTE"])), _scale(size, S["TICK_HOUR"])
    thin, thick = max(1, _scale(size, 1)), max(2, _scale(size, S["PEN_HOUR"]))
    out = []
    for i in range(60):
        length = hour if i % 5 == 0 else minute
        a = i * math.pi / 30
        out.append((cx + int(outer * math.sin(a)), cy - int(outer * math.cos(a)),
                    cx + int((outer - length) * math.sin(a)),
                    cy - int((outer - length) * math.cos(a)),
                    (thick if i % 5 == 0 else thin) / 2))
    return out


def _touches(box, tick):
    x, y, bw, bh = box
    x1, y1, x2, y2, half = tick
    for k in range(21):
        px, py = x1 + (x2 - x1) * k / 20, y1 + (y2 - y1) * k / 20
        if x - half < px < x + bw + half and y - half < py < y + bh + half:
            return True
    return False


def _gauge_points(w, h, size):
    """Points along both side gauge arcs (RingComponent), with half their pen width."""
    cx, cy = w // 2, h // 2
    r, half = _scale(size, R["GAUGE_RADIUS"]), _scale(size, R["GAUGE_WIDTH"]) / 2
    gy = cy + _scale(size, M["ROW_LOWER"])
    pts = []
    for s, mid in ((-1, 180), (1, 0)):
        gx = cx + s * _scale(size, M["COL_X"])
        for k in range(21):
            a = math.radians(mid - 50 + 5 * k)
            pts.append((gx + r * math.cos(a), gy - r * math.sin(a)))
    return pts, half


def _segment_distance(p, tick):
    x1, y1, x2, y2, _half = tick
    dx, dy = x2 - x1, y2 - y1
    t = max(0, min(1, ((p[0] - x1) * dx + (p[1] - y1) * dy) / (dx * dx + dy * dy or 1)))
    return math.hypot(p[0] - x1 - t * dx, p[1] - y1 - t * dy)


@pytest.mark.parametrize("d", DEVICES, ids=lambda d: d["id"])
def test_flux_nothing_touches_minute_ring(d):
    """No text or gauge arc touches a tick of the hairline ring (drawn on every screen)."""
    w, h, size, _sub, boxes, _gauges = _layout(d, CITY_TYPICAL)
    points, half = _gauge_points(w, h, size)
    for tick in _ticks(w, h, size):
        for name, b in boxes.items():
            assert not _touches(b, tick), f"{name} touches the tick at {tick[:2]}"
        for p in points:
            assert _segment_distance(p, tick) > half + tick[4], f"gauge touches {tick[:2]}"
