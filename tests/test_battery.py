"""
Battery rules (CLAUDE.md Section 4) for every face, checked without the SDK:

- Always-on mode on AMOLED screens is the white time only, keyed to the watch sleeping
  (not to Do Not Disturb), moved every minute against burn-in, and lights at most 10% of
  the screen (Garmin's always-on limit) on every AMOLED watch, with the real fonts.
- Sensors are read once a minute: the per-second onUpdate after a wrist turn and
  onPartialUpdate only refresh the seconds and the live heart rate.
- No per-second work when a face shows no seconds and no live heart rate.
"""
import json
import os
import re

import pytest
from PIL import Image

from mc_paths import ROOT, face_dir, faces, face_mc_files

AOD_PIXEL_LIMIT = 0.10
DEVICES = json.load(open(os.path.join(ROOT, "supported-devices.json"), encoding="utf-8"))["devices"]
AMOLED = [d for d in DEVICES if d["display"] == "amoled"]
WIDEST_TIMES = ["08:08", "20:08", "18:58", "00:00"]   # the most lit digits


def _read(*parts):
    return open(os.path.join(ROOT, *parts), encoding="utf-8").read()


def _time_font(face):
    fonts = json.loads(open(os.path.join(face_dir(face), "fonts.json"), encoding="utf-8").read())
    return next(f["id"] for f in fonts["fonts"] if f["id"].endswith("Time")).lower()


def _lit_pixels(folder, font, text):
    """Pixels the text lights (alpha > 25%) in the generated bitmap font."""
    fnt = open(os.path.join(folder, font + ".fnt"), encoding="utf-8").read()
    png = Image.open(os.path.join(folder, font + ".png")).convert("RGBA")
    glyphs = {}
    for line in fnt.splitlines():
        if line.startswith("char "):
            kv = dict(re.findall(r"(\w+)=(-?\d+)", line))
            glyphs[chr(int(kv["id"]))] = kv
    lit = 0
    for ch in text:
        g = glyphs[ch]
        x, y, w, h = (int(g[k]) for k in ("x", "y", "width", "height"))
        if w and h:
            alpha = png.crop((x, y, x + w, y + h)).getchannel("A")
            lit += sum(1 for a in alpha.tobytes() if a > 64)
    return lit


@pytest.mark.parametrize("face", faces())
@pytest.mark.parametrize("d", AMOLED, ids=lambda d: d["id"])
def test_always_on_lights_at_most_10_percent(face, d):
    size = min(d["width"], d["height"])
    folder = os.path.join(face_dir(face), "resources-fonts", f"s{size}")
    font = _time_font(face)
    worst = max(_lit_pixels(folder, font, t) for t in WIDEST_TIMES)
    share = worst / (d["width"] * d["height"])
    assert share <= AOD_PIXEL_LIMIT, f"{face} always-on lights {share:.1%} on {d['id']}"


def test_always_on_follows_sleep_on_burn_in_screens():
    view = _read("source", "watchface", "FluxView.mc")
    assert re.search(r"isAlwaysOn\s*=\s*_isSleeping\s*&&\s*_isBurnIn", view)
    assert "requiresBurnInProtection" in view
    base = _read("source", "watchface", "BaseFace.mc")
    assert "snapshot.isAlwaysOn" in base and "_getAodShift" in base


@pytest.mark.parametrize("face", faces())
def test_faces_never_key_the_always_on_look_to_do_not_disturb(face):
    for path in face_mc_files(face):
        assert "doNotDisturb" not in open(path, encoding="utf-8").read(), path


def test_sensors_are_read_once_a_minute():
    cache = _read("source", "data", "SensorCache.mc")
    body = re.search(r"function refresh\(\).*?\n    }\n", cache, re.S).group(0)
    head = body[:body.index("try {")]
    assert "clock.min == snap.minute" in head and "refreshLive();" in head


def test_partial_update_does_nothing_when_nothing_is_live():
    view = _read("source", "watchface", "FluxView.mc")
    body = re.search(r"function onPartialUpdate.*?\n    }\n", view, re.S).group(0)
    assert body.index("needsPartialUpdate()") < body.index("refreshLive()")
