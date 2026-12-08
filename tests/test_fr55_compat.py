"""
Forerunner 55 compatibility tests — simulate the FR55's feature set against the source.

The FR55 has no barometer and no Pulse Ox sensor, and exposes Connect IQ API level 3.4.
On a real watch, touching a member or function the device lacks is a fatal
"Symbol Not Found Error" that try/catch cannot catch (the watch shows the IQ! screen).
The Monkey C compiler does NOT catch this, so these tests do: every optional member or
API 4.x function must be guarded with a `has :symbol` check before it is used.

Runs against source/*.mc files directly — no Monkey C compiler needed.
"""
import glob
import os
import re

import pytest

from mc_paths import ROOT, SOURCE_DIR, all_mc_files, face_dir, faces

# Symbols that may be missing at runtime on the Forerunner 55 (or other devices),
# with the reason. Using any of them requires a `has :<symbol>` guard.
FR55_OPTIONAL_SYMBOLS = {
    # ActivityMonitor.Info — barometer-dependent, absent on FR55
    "floorsClimbed": "ActivityMonitor.Info: needs a barometer (FR55 has none)",
    "floorsDescended": "ActivityMonitor.Info: needs a barometer (FR55 has none)",
    "floorsClimbedGoal": "ActivityMonitor.Info: needs a barometer (FR55 has none)",
    "metersClimbed": "ActivityMonitor.Info: needs a barometer (FR55 has none)",
    "activeMinutesWeek": "ActivityMonitor.Info: not on every device",
    # System.Stats
    "batteryInDays": "System.Stats: API 3.3+, not on every device",
    "charging": "System.Stats: not on every device",
    # SensorHistory functions — device-dependent
    "getHeartRateHistory": "SensorHistory: device-dependent",
    "getStressHistory": "SensorHistory: device-dependent",
    "getBodyBatteryHistory": "SensorHistory: device-dependent",
    "getPulseOxHistory": "SensorHistory: needs a Pulse Ox sensor (FR55 has none)",
    "getOxygenSaturationHistory": "SensorHistory: needs a Pulse Ox sensor (FR55 has none)",
    "getElevationHistory": "SensorHistory: needs a barometer (FR55 has none)",
    "getPressureHistory": "SensorHistory: needs a barometer (FR55 has none)",
    "getTemperatureHistory": "SensorHistory: not on FR55",
    # UserProfile functions — checked like the others so a watch without them never crashes
    "getHeartRateZones": "UserProfile: heart rate zones, device-dependent",
    "getCurrentSport": "UserProfile: device-dependent",
    # API 4.x functions — FR55 exposes API level 3.4
    "createBufferedBitmap": "Graphics: API 4.0+ (FR55 is API 3.4)",
    "getVectorFont": "Graphics: API 4.2+ (FR55 is API 3.4)",
    "getSunrise": "Weather: API 4.1+ (FR55 is API 3.4)",
    "getCurrentConditions": "Weather: API 3.2+, not on every device",
    "getSunset": "Weather: API 4.1+ (FR55 is API 3.4)",
    # Extra data fields: members that not every device or API level has
    "activeMinutesDay": "ActivityMonitor.Info: not on every device",
    "activeMinutesWeekGoal": "ActivityMonitor.Info: not on every device",
    "moveBarLevel": "ActivityMonitor.Info: not on every device",
    "timeToRecovery": "ActivityMonitor.Info: API 3.3+, device-dependent",
    "respirationRate": "ActivityMonitor.Info: API 3.2+, device-dependent",
    "restingHeartRate": "UserProfile.Profile: device-dependent",
    "averageRestingHeartRate": "UserProfile.Profile: API 3.3+, device-dependent",
    "vo2maxRunning": "UserProfile.Profile: device-dependent",
    "phoneConnected": "System.DeviceSettings: not on every device",
    "alarmCount": "System.DeviceSettings: not on every device",
    "feelsLikeTemperature": "Weather.CurrentConditions: may be missing",
    "highTemperature": "Weather.CurrentConditions: may be missing",
    "lowTemperature": "Weather.CurrentConditions: may be missing",
    "precipitationChance": "Weather.CurrentConditions: may be missing",
    "windSpeed": "Weather.CurrentConditions: may be missing",
    "windBearing": "Weather.CurrentConditions: may be missing",
    "observationLocationName": "Weather.CurrentConditions: may be missing",
    "observationLocationPosition": "Weather.CurrentConditions: may be missing",
    "currentLocation": "Activity.Info: may be missing",
}

# How many lines above a use a `has` guard may sit (covers `if (x has :foo) {` blocks).
GUARD_WINDOW = 4


def _mc_files() -> list[str]:
    return all_mc_files()


def _strip_comment(line: str) -> str:
    return line.split("//", 1)[0]


def _unguarded_uses(path: str) -> list[str]:
    with open(path) as f:
        lines = [_strip_comment(l) for l in f.read().splitlines()]
    problems = []
    for i, line in enumerate(lines):
        for symbol, reason in FR55_OPTIONAL_SYMBOLS.items():
            # A use is `.symbol` (member access or call), not the `:symbol` in a has-check.
            # SensorSnapshot fields share some names but are our own, always-present fields.
            if not re.search(rf"(?<!snapshot)\.{symbol}\b", line):
                continue
            window = "\n".join(lines[max(0, i - GUARD_WINDOW): i + 1])
            if not re.search(rf"\bhas\s*:{symbol}\b", window):
                rel = os.path.relpath(path, ROOT)
                problems.append(f"{rel}:{i + 1}: '.{symbol}' without 'has :{symbol}' — {reason}")
    return problems


@pytest.mark.parametrize("path", _mc_files(), ids=lambda p: os.path.relpath(p, ROOT))
def test_optional_symbols_are_guarded_with_has(path):
    problems = _unguarded_uses(path)
    assert not problems, (
        "These would crash a Forerunner 55 with 'Symbol Not Found Error':\n  "
        + "\n  ".join(problems)
    )


def test_detector_catches_unguarded_floors_climbed(tmp_path):
    """Self-check: the exact pattern that crashed the FR55 must be flagged."""
    bad = tmp_path / "Bad.mc"
    bad.write_text(
        "var activity = ActivityMonitor.getInfo();\n"
        "var floors = (activity.floorsClimbed != null) ? activity.floorsClimbed : 0;\n"
    )
    assert _unguarded_uses(str(bad))


def test_detector_accepts_guarded_floors_climbed(tmp_path):
    good = tmp_path / "Good.mc"
    good.write_text(
        "var floors = 0;\n"
        "if (activity has :floorsClimbed && activity.floorsClimbed != null) {\n"
        "    floors = activity.floorsClimbed;\n"
        "}\n"
    )
    assert not _unguarded_uses(str(good))


def test_manifest_min_sdk_allows_fr55():
    """FR55 exposes API 3.4 — a higher minSdkVersion blocks or breaks the install."""
    for face in faces():
        with open(os.path.join(face_dir(face), "manifest.xml")) as f:
            m = re.search(r'minSdkVersion="(\d+)\.(\d+)', f.read())
        assert m, f"minSdkVersion missing from faces/{face}/manifest.xml"
        assert (int(m.group(1)), int(m.group(2))) <= (3, 4)


def test_date_lookup_safe_for_every_weekday():
    """Gregorian day_of_week is 1..7; DAY_NAMES has 7 entries (index 0..6)."""
    with open(os.path.join(face_dir("flux"), "source", "DateComponent.mc")) as f:
        src = f.read()
    assert re.search(r"DAY_NAMES\[[^\]]*dayOfWeek\s*-\s*1", src), (
        "DateComponent must index DAY_NAMES with dayOfWeek - 1 (Saturday = 7 overflows)"
    )
