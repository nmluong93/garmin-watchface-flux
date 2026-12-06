"""
Tests for multi-watch support: supported-devices.json, manifest.xml, README, CI matrix,
and the screen scaling in LayoutUtils.mc.

supported-devices.json is the single list of watches. manifest.xml and the README must
match it, and CI runs the simulator UI tests on one watch per screen size and shape.

Reference: source/utils/LayoutUtils.mc, scripts/ci/list-devices.py
"""
import glob
import json
import os
import re
import subprocess
import sys

import pytest

ROOT = os.path.join(os.path.dirname(__file__), "..")
SUPPORTED = os.path.join(ROOT, "supported-devices.json")
SCRIPT = os.path.join(ROOT, "scripts", "ci", "list-devices.py")


def _devices():
    with open(SUPPORTED, encoding="utf-8") as fh:
        return json.load(fh)["devices"]


def _read(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as fh:
        return fh.read()


def _short_name(name):
    return re.sub(r"[®™]", "", name.split(" / ")[0]).strip()


def _screen(d):
    return (d["width"], d["height"], d["shape"])


# ---------------------------------------------------------------------------
# supported-devices.json <-> manifest.xml <-> README <-> CI
# ---------------------------------------------------------------------------

def test_manifest_lists_exactly_the_supported_watches():
    manifest_ids = set(re.findall(r'<iq:product id="([^"]+)"/>', _read("manifest.xml")))
    json_ids = {d["id"] for d in _devices()}
    assert manifest_ids == json_ids, (
        f"manifest only: {sorted(manifest_ids - json_ids)}, "
        f"json only: {sorted(json_ids - manifest_ids)}"
    )


def test_manifest_min_sdk_matches_supported_list():
    with open(SUPPORTED, encoding="utf-8") as fh:
        min_api = json.load(fh)["minApiLevel"]
    assert f'minSdkVersion="{min_api}"' in _read("manifest.xml")
    for d in _devices():
        version = tuple(int(p) for p in d["ciq"].split("."))
        assert version >= tuple(int(p) for p in min_api.split(".")), d["id"]


def test_every_screen_size_has_exactly_one_simulator_test_watch():
    tested = {}
    for d in _devices():
        if d["simulatorTest"]:
            assert _screen(d) not in tested, f"two test watches for {_screen(d)}"
            tested[_screen(d)] = d["id"]
    missing = {_screen(d) for d in _devices()} - set(tested)
    assert not missing, f"screen sizes without a simulator test watch: {sorted(missing)}"


def test_forerunner_55_stays_a_simulator_test_watch():
    fr55 = [d for d in _devices() if d["id"] == "fr55"]
    assert fr55 and fr55[0]["simulatorTest"]


def test_readme_lists_every_supported_watch():
    readme = _read("README.md")
    missing = [d["id"] for d in _devices() if f"`{d['id']}`" not in readme]
    assert not missing, f"README is missing: {missing}"


def test_readme_table_is_up_to_date():
    """Regenerate with: python3 scripts/ci/list-devices.py --readme"""
    readme = _read("README.md")
    m = re.search(r"<!-- devices:start[^>]*-->\n(.*?)\n<!-- devices:end -->", readme, re.S)
    assert m, "devices markers missing from README.md"
    out = subprocess.run([sys.executable, SCRIPT, "--readme", SUPPORTED],
                         capture_output=True, text=True, check=True).stdout.strip()
    assert m.group(1).strip() == out


def test_ci_matrix_comes_from_supported_devices():
    out = subprocess.run([sys.executable, SCRIPT, "--matrix", SUPPORTED],
                         capture_output=True, text=True, check=True).stdout
    matrix = json.loads(out)
    assert {m["id"] for m in matrix} == {d["id"] for d in _devices() if d["simulatorTest"]}
    fr55 = [m for m in matrix if m["id"] == "fr55"][0]
    assert fr55["name"] == "Forerunner 55"   # job name "Simulator Tests (Forerunner 55)"
    workflow = _read(".github", "workflows", "build.yml")
    assert "list-devices.py --matrix supported-devices.json" in workflow
    assert "Simulator Tests (${{ matrix.name }})" in workflow
    assert "pull_request:" in workflow


def test_supported_mode_keeps_simulator_picks(tmp_path):
    """--supported regenerates the list from Garmin's device files and keeps the picks."""
    dev = tmp_path / "fr55"
    dev.mkdir()
    (dev / "compiler.json").write_text(json.dumps({
        "displayName": "Forerunner® 55", "resolution": {"width": 208, "height": 208},
        "deviceFamily": "round-208x208", "displayType": "mip", "bitsPerPixel": 4,
        "partNumbers": [{"connectIQVersion": "3.4.6"}],
        "appTypes": [{"type": "watchFace", "memoryLimit": 98304}],
    }))
    old = tmp_path / "fr45"
    old.mkdir()
    (old / "compiler.json").write_text(json.dumps({
        "displayName": "Forerunner® 45", "resolution": {"width": 208, "height": 208},
        "deviceFamily": "round-208x208", "partNumbers": [{"connectIQVersion": "1.4.5"}],
        "appTypes": [{"type": "watchFace"}],
    }))
    out = subprocess.run([sys.executable, SCRIPT, "--supported", str(tmp_path)],
                         capture_output=True, text=True, check=True).stdout
    devices = json.loads(out)["devices"]
    assert [d["id"] for d in devices] == ["fr55"]          # API 1.4 watch left out
    assert devices[0]["simulatorTest"] is True


# ---------------------------------------------------------------------------
# Layout code: every offset goes through LayoutUtils
# ---------------------------------------------------------------------------

def test_components_scale_every_layout_offset():
    """A raw `cy + ROW_...` or `cx + 72` would only fit the 208 px screen."""
    raw = re.compile(
        r"c[xy]\s*[+-]\s*(MetricsComponent\.)?(ROW_\w+|COL_X|SECONDS_\w)|c[xy]\s*[+-]\s*\d{2,}"
    )
    offenders = []
    for path in glob.glob(os.path.join(ROOT, "source", "components", "*.mc")) + \
            glob.glob(os.path.join(ROOT, "source", "layers", "*.mc")) + \
            glob.glob(os.path.join(ROOT, "source", "watchface", "*.mc")):
        for n, line in enumerate(open(path, encoding="utf-8"), 1):
            if raw.search(line):
                offenders.append(f"{os.path.basename(path)}:{n}: {line.strip()}")
    assert not offenders, "unscaled layout offsets:\n" + "\n".join(offenders)


# ---------------------------------------------------------------------------
# LayoutUtils — ported from Monkey C (keep in sync with source/utils/LayoutUtils.mc)
# ---------------------------------------------------------------------------

DESIGN_SIZE = 208


def _mc_div(a, b):
    """Monkey C integer division truncates toward zero."""
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b > 0) else -q


def scale(size, value):
    return _mc_div(value * size, DESIGN_SIZE)


def icon_scale(size):
    return max(1, (size + DESIGN_SIZE // 2) // DESIGN_SIZE)


def is_box_on_screen(x, y, w, h, sw, sh, is_round):
    if x < 0 or y < 0 or x + w > sw or y + h > sh:
        return False
    if not is_round:
        return True
    cx, cy = sw // 2, sh // 2
    r = cx if sw < sh else cy
    return all((px - cx) ** 2 + (py - cy) ** 2 <= r * r
               for px, py in ((x, y), (x + w, y), (x, y + h), (x + w, y + h)))


SCREEN_SIZES = sorted({min(d["width"], d["height"]) for d in json.load(
    open(SUPPORTED, encoding="utf-8"))["devices"]})


@pytest.mark.parametrize("size", SCREEN_SIZES)
def test_scale_maps_design_to_screen(size):
    assert scale(size, DESIGN_SIZE) == size
    assert scale(size, 0) == 0
    assert scale(size, -72) < 0 and scale(size, -72) == -scale(size, 72)


@pytest.mark.parametrize("size", SCREEN_SIZES)
def test_icon_zoom_is_whole_and_grows_with_the_screen(size):
    assert icon_scale(size) == (1 if size < 312 else 2)


@pytest.mark.parametrize("size", SCREEN_SIZES)
def test_design_rows_stay_inside_round_screens(size):
    """The outermost rows (top battery, bottom field) stay inside the circle when scaled."""
    for row in (-72, 78):
        y = size // 2 + scale(size, row)
        half_w = scale(size, 30)
        assert is_box_on_screen(size // 2 - half_w, y - scale(size, 8), 2 * half_w,
                                scale(size, 16), size, size, True), (size, row)


def test_box_check_handles_corners_and_edges():
    assert is_box_on_screen(90, 90, 28, 28, 208, 208, True)
    assert not is_box_on_screen(0, 0, 20, 20, 208, 208, True)      # corner outside circle
    assert is_box_on_screen(0, 0, 20, 20, 240, 240, False)         # fine on a square screen
    assert not is_box_on_screen(-1, 50, 10, 10, 240, 240, False)
    assert not is_box_on_screen(230, 50, 20, 10, 240, 240, False)


def test_layout_utils_source_matches_port():
    src = _read("source", "utils", "LayoutUtils.mc")
    assert "static const DESIGN_SIZE = 208;" in src
    assert "return designValue * getScreenSize(dc) / DESIGN_SIZE;" in src
    assert "var zoom = (getScreenSize(dc) + DESIGN_SIZE / 2) / DESIGN_SIZE;" in src


# ---------------------------------------------------------------------------
# Rajdhani fonts: one font set per screen size, wired to every watch in monkey.jungle
# (scripts/fonts/make-fonts.py generates both).
# ---------------------------------------------------------------------------

def _jungle_font_paths():
    paths = {}
    for line in _read("monkey.jungle").splitlines():
        m = re.match(r"^(\w+)\.resourcePath = \$\(base\.resourcePath\);(resources-fonts/\w+)$",
                     line.strip())
        if m:
            paths[m.group(1)] = m.group(2)
    return paths


def test_every_watch_gets_a_font_set():
    paths = _jungle_font_paths()
    for d in _devices():
        assert d["id"] in paths, f"{d['id']} has no font line in monkey.jungle (run make-fonts.py)"
        size = min(d["width"], d["height"])
        expected = f"resources-fonts/s{size}" + ("m" if d["bpp"] == 1 else "")
        assert paths[d["id"]] == expected, f"{d['id']} uses {paths[d['id']]}, want {expected}"


def test_font_sets_are_complete():
    for folder in set(_jungle_font_paths().values()):
        xml = _read(folder, "fonts.xml")
        for font_id in ("FluxSmall", "FluxTime"):
            name = font_id.lower()
            assert f'id="{font_id}"' in xml, f"{folder}/fonts.xml lacks {font_id}"
            fnt = _read(folder, name + ".fnt")
            assert f'file="{name}.png"' in fnt
            assert os.path.isfile(os.path.join(ROOT, folder, name + ".png"))
        small = _read(folder, "fluxsmall.fnt")
        for ch in "0123456789%°:-/ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz":
            assert f"char id={ord(ch)} " in small, f"{folder} small font lacks {ch!r}"
        time = _read(folder, "fluxtime.fnt")
        for ch in "0123456789:":
            assert f"char id={ord(ch)} " in time, f"{folder} time font lacks {ch!r}"


def test_font_license_is_bundled():
    assert "SIL Open Font License" in _read("assets", "fonts", "OFL.txt")
