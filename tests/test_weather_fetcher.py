"""
Tests for WeatherFetcher.mc logic — age validation, staleness, free API constraints.

The WeatherFetcher itself calls Garmin Storage/System APIs, so we test the
pure logic: age calculation, staleness threshold, and URL format validation
for yr.no and Open-Meteo (FREE CONSTRAINT — CLAUDE.md Section 7).

Reference: source/data/WeatherFetcher.mc
"""
import re
import pytest


# ---------------------------------------------------------------------------
# WeatherFetcher constants — must match WeatherFetcher.mc exactly
# ---------------------------------------------------------------------------

MAX_WEATHER_AGE_MS = 30 * 60 * 1000  # 30 minutes in milliseconds

KEY_WEATHER_TEMP      = "wx_temp"
KEY_WEATHER_CONDITION = "wx_cond"
KEY_WEATHER_HUMIDITY  = "wx_hum"
KEY_WEATHER_TIMESTAMP = "wx_ts"


def is_weather_stale(current_timer_ms: int, stored_timestamp_ms: int) -> bool:
    """Returns True if the stored weather reading is too old to use."""
    age = current_timer_ms - stored_timestamp_ms
    return age > MAX_WEATHER_AGE_MS


def weather_is_valid(temp: int | None) -> bool:
    """Returns True if the temperature value represents a real reading."""
    return temp is not None and temp != -999


# ---------------------------------------------------------------------------
# Tests — age / staleness
# ---------------------------------------------------------------------------

class TestWeatherAge:
    def test_max_age_is_30_minutes(self):
        assert MAX_WEATHER_AGE_MS == 30 * 60 * 1000

    def test_fresh_data_not_stale(self):
        now = 100_000
        ts  = 100_000  # just stored
        assert not is_weather_stale(now, ts)

    def test_data_29_min_old_not_stale(self):
        now = 29 * 60 * 1000
        ts  = 0
        assert not is_weather_stale(now, ts)

    def test_data_exactly_30_min_not_stale(self):
        # Boundary: exactly at limit is NOT stale (> not >=)
        now = MAX_WEATHER_AGE_MS
        ts  = 0
        assert not is_weather_stale(now, ts)

    def test_data_30_min_plus_1ms_is_stale(self):
        now = MAX_WEATHER_AGE_MS + 1
        ts  = 0
        assert is_weather_stale(now, ts)

    def test_data_1_hour_old_is_stale(self):
        now = 60 * 60 * 1000
        ts  = 0
        assert is_weather_stale(now, ts)

    def test_typical_fetch_cycle(self):
        # Phone syncs every ~15 min — data should stay fresh between syncs
        ts  = 1_000_000
        now = ts + (15 * 60 * 1000)
        assert not is_weather_stale(now, ts)


# ---------------------------------------------------------------------------
# Tests — weather validity sentinel values
# ---------------------------------------------------------------------------

class TestWeatherValidity:
    def test_valid_temp_0(self):
        assert weather_is_valid(0)

    def test_valid_temp_positive(self):
        assert weather_is_valid(28)   # Typical Ho Chi Minh City temp

    def test_valid_temp_negative(self):
        assert weather_is_valid(-5)   # Cold day

    def test_sentinel_minus_999_invalid(self):
        # -999 is the "unavailable" sentinel in WeatherFetcher
        assert not weather_is_valid(-999)

    def test_none_invalid(self):
        # Storage.getValue returns None when key missing
        assert not weather_is_valid(None)


# ---------------------------------------------------------------------------
# Tests — FREE CONSTRAINT: API URL validation (CLAUDE.md Section 7)
# Verifies that only free-tier weather APIs are used (yr.no / Open-Meteo).
# Any paid API URL in source is an architecture violation.
# ---------------------------------------------------------------------------

class TestFreeApiConstraint:
    """
    These tests scan source code to enforce the FREE CONSTRAINT:
    - yr.no URLs are allowed (free, no key)
    - Open-Meteo URLs are allowed (free, no key)
    - OpenWeatherMap OneCall 3.0 is NEVER allowed (requires credit card)
    - Any URL containing 'api_key', 'appid', or 'token' in source is a violation
    """

    PAID_API_PATTERNS = [
        r"openweathermap\.org/data/3\.0",   # OWM OneCall 3.0 — requires CC
        r"openweathermap\.org.*appid=",      # OWM with key
        r"api\.openweathermap\.org",         # Any OWM endpoint
        r"weather\.visualcrossing\.com",     # Visual Crossing — not free
        r"api\.tomorrow\.io",                # Tomorrow.io — not free
        r"api\.weatherapi\.com",             # WeatherAPI — not free for all features
    ]

    FREE_API_PATTERNS = [
        r"api\.met\.no/weatherapi/locationforecast",  # yr.no
        r"api\.open-meteo\.com/v1/forecast",          # Open-Meteo
    ]

    def _read_source(self) -> str:
        import os
        source_dir = os.path.join(os.path.dirname(__file__), "..", "source")
        combined = ""
        for root, _, files in os.walk(source_dir):
            for name in files:
                if name.endswith(".mc"):
                    with open(os.path.join(root, name)) as f:
                        combined += f.read()
        return combined

    def test_no_paid_api_in_source(self):
        source = self._read_source()
        for pattern in self.PAID_API_PATTERNS:
            matches = re.findall(pattern, source)
            assert not matches, (
                f"FREE CONSTRAINT VIOLATION: paid API pattern '{pattern}' "
                f"found in source: {matches}"
            )

    def test_no_hardcoded_api_keys(self):
        source = self._read_source()
        key_patterns = [
            r'api_key\s*=\s*"[^"]+"',    # api_key = "..."
            r'apiKey\s*=\s*"[^"]+"',      # apiKey = "..."
            r'appid\s*=\s*"[^"]+"',       # appid = "..."
            r'token\s*=\s*"[A-Za-z0-9]{16,}"',  # token = "longsecret"
        ]
        for pattern in key_patterns:
            matches = re.findall(pattern, source)
            assert not matches, (
                f"FREE CONSTRAINT VIOLATION: hardcoded API key pattern "
                f"'{pattern}' found: {matches}"
            )


# ---------------------------------------------------------------------------
# Tests — storage key constants must match between WeatherFetcher and tests
# ---------------------------------------------------------------------------

class TestStorageKeys:
    def test_key_names_are_short(self):
        # Garmin Storage keys should be short strings
        for key in [KEY_WEATHER_TEMP, KEY_WEATHER_CONDITION,
                    KEY_WEATHER_HUMIDITY, KEY_WEATHER_TIMESTAMP]:
            assert len(key) <= 20, f"Storage key '{key}' is too long"

    def test_all_keys_are_unique(self):
        keys = [KEY_WEATHER_TEMP, KEY_WEATHER_CONDITION,
                KEY_WEATHER_HUMIDITY, KEY_WEATHER_TIMESTAMP]
        assert len(keys) == len(set(keys)), "Duplicate storage keys"
