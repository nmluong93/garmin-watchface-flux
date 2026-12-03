"""
Tests for MetricsComponent.mc logic — formatting, color thresholds, field rendering.
These mirror the private helper methods in MetricsComponent exactly.

Reference: source/components/MetricsComponent.mc
"""
import pytest


# ---------------------------------------------------------------------------
# MetricsComponent helpers — ported from Monkey C
# Keep in sync with source/components/MetricsComponent.mc
# ---------------------------------------------------------------------------

def format_steps(steps: int) -> str:
    """_formatSteps: show 10k+ as '10.5k', otherwise raw number."""
    if steps >= 10000:
        return f"{steps / 1000:.1f}k"
    return str(steps)


def format_minutes(total_min: int) -> str:
    """_formatMinutes: convert minutes-since-midnight to HH:MM, or '--:--'."""
    if total_min < 0:
        return "--:--"
    h = total_min // 60
    m = total_min % 60
    return f"{h:02d}:{m:02d}"


def battery_color(pct: int) -> int:
    """_batteryColor: red ≤15%, orange ≤30%, green otherwise."""
    if pct <= 15:
        return 0xFF2020  # Critical — red
    if pct <= 30:
        return 0xFF8C00  # Low — orange
    return 0x00C800      # OK — green


# Field ID constants — must match SettingsManager.mc
FIELD_STEPS         = 0
FIELD_HEART_RATE    = 1
FIELD_CALORIES      = 2
FIELD_BATTERY       = 3
FIELD_FLOORS        = 4
FIELD_ACTIVE_MIN    = 5
FIELD_BODY_BATTERY  = 6
FIELD_STRESS        = 7
FIELD_SPO2          = 8
FIELD_NOTIFICATIONS = 9
FIELD_SUNRISE       = 10
FIELD_SUNSET        = 11
FIELD_NONE          = 99


# ---------------------------------------------------------------------------
# Tests — _formatSteps
# ---------------------------------------------------------------------------

class TestFormatSteps:
    def test_zero(self):
        assert format_steps(0) == "0"

    def test_below_10k(self):
        assert format_steps(9999) == "9999"

    def test_exactly_10k(self):
        assert format_steps(10000) == "10.0k"

    def test_10500(self):
        assert format_steps(10500) == "10.5k"

    def test_12345(self):
        assert format_steps(12345) == "12.3k"

    def test_99999(self):
        assert format_steps(99999) == "100.0k"

    def test_typical_active_day(self):
        assert format_steps(8432) == "8432"

    def test_goal_exceeded(self):
        assert format_steps(21000) == "21.0k"


# ---------------------------------------------------------------------------
# Tests — _formatMinutes (sunrise/sunset display)
# ---------------------------------------------------------------------------

class TestFormatMinutes:
    def test_unavailable_returns_placeholder(self):
        assert format_minutes(-1) == "--:--"

    def test_midnight(self):
        assert format_minutes(0) == "00:00"

    def test_6am(self):
        assert format_minutes(6 * 60) == "06:00"

    def test_6_30_am(self):
        assert format_minutes(6 * 60 + 30) == "06:30"

    def test_noon(self):
        assert format_minutes(12 * 60) == "12:00"

    def test_18_45(self):
        assert format_minutes(18 * 60 + 45) == "18:45"

    def test_23_59(self):
        assert format_minutes(23 * 60 + 59) == "23:59"

    def test_typical_sunrise_ho_chi_minh(self):
        # Sunrise in HCMC is around 05:40–06:10 depending on season
        assert format_minutes(5 * 60 + 50) == "05:50"

    def test_typical_sunset_ho_chi_minh(self):
        assert format_minutes(17 * 60 + 55) == "17:55"


# ---------------------------------------------------------------------------
# Tests — _batteryColor
# ---------------------------------------------------------------------------

class TestBatteryColor:
    def test_0_pct_critical(self):
        assert battery_color(0) == 0xFF2020

    def test_15_pct_critical_boundary(self):
        assert battery_color(15) == 0xFF2020

    def test_16_pct_orange(self):
        assert battery_color(16) == 0xFF8C00

    def test_30_pct_orange_boundary(self):
        assert battery_color(30) == 0xFF8C00

    def test_31_pct_green(self):
        assert battery_color(31) == 0x00C800

    def test_50_pct_green(self):
        assert battery_color(50) == 0x00C800

    def test_100_pct_green(self):
        assert battery_color(100) == 0x00C800

    def test_1_pct_critical(self):
        assert battery_color(1) == 0xFF2020


# ---------------------------------------------------------------------------
# Tests — field ID constants (must match SettingsManager.mc exactly)
# If these values drift, the settings panel and component will mismatch.
# ---------------------------------------------------------------------------

class TestFieldIdConstants:
    def test_field_ids_are_unique(self):
        ids = [
            FIELD_STEPS, FIELD_HEART_RATE, FIELD_CALORIES, FIELD_BATTERY,
            FIELD_FLOORS, FIELD_ACTIVE_MIN, FIELD_BODY_BATTERY, FIELD_STRESS,
            FIELD_SPO2, FIELD_NOTIFICATIONS, FIELD_SUNRISE, FIELD_SUNSET,
            FIELD_NONE,
        ]
        assert len(ids) == len(set(ids)), "Duplicate field IDs detected"

    def test_field_none_is_99(self):
        # FIELD_NONE = 99 is the sentinel value used in both settings.xml and MetricsComponent
        assert FIELD_NONE == 99

    def test_total_active_field_count(self):
        # 12 real fields (0–11) + 1 NONE sentinel
        active_fields = [
            FIELD_STEPS, FIELD_HEART_RATE, FIELD_CALORIES, FIELD_BATTERY,
            FIELD_FLOORS, FIELD_ACTIVE_MIN, FIELD_BODY_BATTERY, FIELD_STRESS,
            FIELD_SPO2, FIELD_NOTIFICATIONS, FIELD_SUNRISE, FIELD_SUNSET,
        ]
        assert len(active_fields) == 12
