"""
Architecture conformance tests — enforce CLAUDE.md rules against the actual source tree.
These tests are the automated equivalent of the pre-commit checklist in CLAUDE.md Section 8.4.

Runs against source/*.mc files directly — no Monkey C compiler needed.
"""
import os
import re
import glob
import pytest

SOURCE_DIR = os.path.join(os.path.dirname(__file__), "..", "source")


def _read_file(path: str) -> str:
    with open(path) as f:
        return f.read()


def _source_files(pattern: str) -> list[str]:
    return glob.glob(os.path.join(SOURCE_DIR, pattern))


def _all_mc_files() -> list[str]:
    return glob.glob(os.path.join(SOURCE_DIR, "**", "*.mc"), recursive=True)


# ---------------------------------------------------------------------------
# Section 2: Architecture — data flow isolation
# ---------------------------------------------------------------------------

class TestDataFlowIsolation:
    """CLAUDE.md Section 2.2: Components never read Garmin APIs directly."""

    GARMIN_SENSOR_APIS = [
        r"\bActivity\.",
        r"\bActivityMonitor\.",
        r"\bSensorHistory\.",
        r"\bHeartRateIterator\b",
        r"\bUserProfile\.",
    ]

    def test_components_dont_call_garmin_sensor_apis(self):
        component_files = _source_files("components/*.mc")
        assert component_files, "No component files found"
        for path in component_files:
            src = _read_file(path)
            for pattern in self.GARMIN_SENSOR_APIS:
                matches = re.findall(pattern, src)
                assert not matches, (
                    f"CLAUDE.md 2.2 VIOLATION: {os.path.basename(path)} "
                    f"calls Garmin sensor API '{pattern}' directly. "
                    f"Use SensorCache instead."
                )

    def test_layers_dont_call_garmin_sensor_apis(self):
        layer_files = _source_files("layers/*.mc")
        assert layer_files, "No layer files found"
        for path in layer_files:
            src = _read_file(path)
            for pattern in self.GARMIN_SENSOR_APIS:
                matches = re.findall(pattern, src)
                assert not matches, (
                    f"CLAUDE.md 2.2 VIOLATION: {os.path.basename(path)} "
                    f"calls Garmin sensor API '{pattern}' directly."
                )


class TestSettingsIsolation:
    """CLAUDE.md Section 2.3: Only SettingsManager reads Application.Properties."""

    SETTINGS_PATTERNS = [
        r"Application\.Properties",
        r"\bgetProperty\b",
        r"\bsetProperty\b",
    ]

    ALLOWED_FILES = {"SettingsManager.mc"}

    def test_settings_only_read_in_settings_manager(self):
        all_files = _all_mc_files()
        for path in all_files:
            name = os.path.basename(path)
            if name in self.ALLOWED_FILES:
                continue
            src = _read_file(path)
            for pattern in self.SETTINGS_PATTERNS:
                matches = re.findall(pattern, src)
                assert not matches, (
                    f"CLAUDE.md 2.3 VIOLATION: {name} reads settings directly "
                    f"via '{pattern}'. Use SettingsManager only."
                )


class TestNetworkIsolation:
    """CLAUDE.md Section 4.2: Network calls only in WeatherFetcher."""

    NETWORK_PATTERNS = [
        r"\bCommunications\.",
        r"\bmakeWebRequest\b",
        r"\bmakeJsonRequest\b",
        r"\bBluetoothLowEnergy\.",
    ]

    ALLOWED_FILES = {"WeatherFetcher.mc"}

    def test_network_calls_only_in_weather_fetcher(self):
        all_files = _all_mc_files()
        for path in all_files:
            name = os.path.basename(path)
            if name in self.ALLOWED_FILES:
                continue
            src = _read_file(path)
            for pattern in self.NETWORK_PATTERNS:
                matches = re.findall(pattern, src)
                assert not matches, (
                    f"CLAUDE.md 4.2 VIOLATION: {name} makes network call "
                    f"via '{pattern}'. Only WeatherFetcher may fetch."
                )


# ---------------------------------------------------------------------------
# Section 3: Naming conventions
# ---------------------------------------------------------------------------

class TestNamingConventions:
    """CLAUDE.md Section 3: File naming and class structure."""

    def test_all_source_files_are_pascal_case(self):
        """File names must be PascalCase.mc — no snake_case or camelCase."""
        for path in _all_mc_files():
            name = os.path.splitext(os.path.basename(path))[0]
            assert re.match(r"^[A-Z][A-Za-z0-9]+$", name), (
                f"CLAUDE.md 3.1 VIOLATION: '{name}.mc' is not PascalCase"
            )

    def test_no_abbreviations_in_file_names(self):
        """CLAUDE.md 3.1: No abbreviations — WeatherFetcher not WthFetch."""
        banned = ["WthFetch", "SnsrCch", "MtrComp", "RngComp", "TmComp"]
        for path in _all_mc_files():
            name = os.path.basename(path)
            for abbr in banned:
                assert abbr not in name, (
                    f"CLAUDE.md 3.1 VIOLATION: '{name}' uses banned abbreviation '{abbr}'"
                )

    def test_each_file_has_purpose_comment(self):
        """CLAUDE.md 6.1: Every class must have a '// Purpose:' comment at the top."""
        for path in _all_mc_files():
            src = _read_file(path)
            # Check within first 5 lines
            first_lines = "\n".join(src.splitlines()[:5])
            assert "// Purpose:" in first_lines, (
                f"CLAUDE.md 6.1 VIOLATION: {os.path.basename(path)} "
                f"missing '// Purpose:' comment at top of file"
            )


# ---------------------------------------------------------------------------
# Section 4: Battery & Performance
# ---------------------------------------------------------------------------

class TestBatteryRules:
    """CLAUDE.md Section 4.1: Performance-critical rendering rules."""

    def test_no_dc_clear_in_partial_update(self):
        """
        CLAUDE.md 4.1: Never call dc.clear() + full redraw every second.
        onPartialUpdate must only redraw the dirty seconds region.
        """
        view_path = os.path.join(SOURCE_DIR, "watchface", "FluxView.mc")
        src = _read_file(view_path)
        # Find onPartialUpdate method body
        partial = re.search(
            r"function onPartialUpdate\s*\(.*?\{(.*?)(?=\n\s*function |\Z)",
            src, re.DOTALL
        )
        if partial:
            body = partial.group(1)
            assert "dc.clear()" not in body, (
                "CLAUDE.md 4.1 VIOLATION: onPartialUpdate calls dc.clear() — "
                "use dirty region redraw only"
            )

    def test_no_new_object_in_on_update_comment_check(self):
        """
        CLAUDE.md 4.1: No object allocation inside onUpdate/onPartialUpdate.
        Check that 'new' keyword does not appear in these method bodies.
        """
        view_path = os.path.join(SOURCE_DIR, "watchface", "FluxView.mc")
        src = _read_file(view_path)
        for method in ["onUpdate", "onPartialUpdate"]:
            match = re.search(
                rf"function {method}\s*\(.*?\{{(.*?)(?=\n\s*function |\Z)",
                src, re.DOTALL
            )
            if match:
                body = match.group(1)
                new_calls = re.findall(r"\bnew\s+\w+", body)
                assert not new_calls, (
                    f"CLAUDE.md 4.1 VIOLATION: {method}() allocates objects: "
                    f"{new_calls}. Allocate in onShow() instead."
                )

    def test_no_timer_for_network_polling(self):
        """CLAUDE.md 4.2: Never start a timer purely for network polling."""
        for path in _all_mc_files():
            name = os.path.basename(path)
            if name == "WeatherFetcher.mc":
                src = _read_file(path)
                timer_matches = re.findall(r"\bTimer\b.*\bstart\b", src)
                assert not timer_matches, (
                    f"CLAUDE.md 4.2 VIOLATION: WeatherFetcher uses a Timer for polling. "
                    f"Use onStorageChanged only."
                )


# ---------------------------------------------------------------------------
# Section 7: FREE CONSTRAINT
# ---------------------------------------------------------------------------

class TestFreeConstraint:
    """CLAUDE.md Section 7: All features must be free — no paid APIs."""

    PAID_API_PATTERNS = [
        (r"openweathermap\.org", "OpenWeatherMap (requires credit card for OneCall 3.0)"),
        (r"api\.tomorrow\.io", "Tomorrow.io (not free)"),
        (r"weather\.visualcrossing\.com", "Visual Crossing (not free)"),
        (r"api\.weatherapi\.com", "WeatherAPI (limited free tier)"),
        (r"api\.darksky\.net", "Dark Sky (Apple — not free)"),
    ]

    def test_no_paid_weather_api(self):
        all_src = "\n".join(_read_file(p) for p in _all_mc_files())
        for pattern, name in self.PAID_API_PATTERNS:
            assert not re.search(pattern, all_src), (
                f"CLAUDE.md 7 VIOLATION: Paid API '{name}' found in source. "
                f"Use yr.no or Open-Meteo (both free, no key required)."
            )

    def test_no_hardcoded_api_keys(self):
        all_src = "\n".join(_read_file(p) for p in _all_mc_files())
        key_patterns = [
            r'(?i)api_key\s*=\s*"[A-Za-z0-9]{8,}"',
            r'(?i)apiKey\s*=\s*"[A-Za-z0-9]{8,}"',
            r'(?i)appid\s*=\s*"[A-Za-z0-9]{8,}"',
        ]
        for pattern in key_patterns:
            matches = re.findall(pattern, all_src)
            assert not matches, (
                f"CLAUDE.md 7 VIOLATION: Hardcoded API key detected: {matches}"
            )

    def test_no_pro_feature_gate(self):
        """CLAUDE.md 7: No paywall, no pro tier, all features unlocked for everyone."""
        all_src = "\n".join(_read_file(p) for p in _all_mc_files())
        gate_patterns = [r"\bpro\b", r"\bpremium\b", r"\bunlock\b", r"\blicense\b"]
        for pattern in gate_patterns:
            matches = re.findall(pattern, all_src, re.IGNORECASE)
            # Comments mentioning 'pro' in context of Carbon Elite analysis are OK,
            # but actual gate logic is not
            assert len(matches) == 0 or all(
                # Only allow in comments
                any(
                    line.strip().startswith("//")
                    for line in "\n".join(_read_file(p) for p in _all_mc_files()).splitlines()
                    if re.search(pattern, line, re.IGNORECASE)
                )
                for _ in matches
            ), f"CLAUDE.md 7 VIOLATION: Feature gate '{pattern}' found in source"


# ---------------------------------------------------------------------------
# Section 9: Folder structure
# ---------------------------------------------------------------------------

class TestFolderStructure:
    """CLAUDE.md Section 9: Canonical folder structure must be maintained."""

    REQUIRED_FILES = [
        "app/FluxApp.mc",
        "watchface/FluxView.mc",
        "layers/StaticLayer.mc",
        "layers/DynamicLayer.mc",
        "components/TimeComponent.mc",
        "components/DateComponent.mc",
        "components/MetricsComponent.mc",
        "components/WeatherComponent.mc",
        "components/RingComponent.mc",
        "data/SensorCache.mc",
        "data/SensorSnapshot.mc",
        "data/WeatherFetcher.mc",
        "settings/SettingsManager.mc",
        "utils/DrawUtils.mc",
        "utils/MathUtils.mc",
    ]

    def test_all_required_files_exist(self):
        for rel_path in self.REQUIRED_FILES:
            full_path = os.path.join(SOURCE_DIR, rel_path)
            assert os.path.isfile(full_path), (
                f"CLAUDE.md 9 VIOLATION: Required file missing: source/{rel_path}"
            )

    def test_no_mc_files_at_source_root(self):
        """Files must be in subfolders, not dumped at source/ root."""
        root_mc = glob.glob(os.path.join(SOURCE_DIR, "*.mc"))
        assert not root_mc, (
            f"CLAUDE.md 9 VIOLATION: .mc files found at source/ root "
            f"(must be in subfolders): {[os.path.basename(f) for f in root_mc]}"
        )

    def test_manifest_exists(self):
        manifest = os.path.join(SOURCE_DIR, "..", "manifest.xml")
        assert os.path.isfile(manifest), "manifest.xml missing from project root"

    def test_fr55_in_manifest(self):
        """FR55 must be listed as a supported device."""
        manifest_path = os.path.join(SOURCE_DIR, "..", "manifest.xml")
        content = _read_file(manifest_path)
        assert '<iq:product id="fr55"/>' in content, (
            "Forerunner 55 (official id fr55) is not listed in manifest.xml"
        )
