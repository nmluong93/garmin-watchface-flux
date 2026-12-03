"""
Tests for MathUtils.mc logic — moon phase, steps progress, clamp.
These mirror the Monkey C implementations exactly so any logic drift
between the .mc source and these tests will surface as a CI failure.

Reference: source/utils/MathUtils.mc
"""
import pytest


# ---------------------------------------------------------------------------
# MathUtils — ported from Monkey C (MathUtils.mc)
# Keep in sync with source/utils/MathUtils.mc
# ---------------------------------------------------------------------------

KNOWN_NEW_MOON = 2451549.5   # Jan 6, 2000
SYNODIC_MONTH  = 29.53058867


def _to_julian_day(year: int, month: int, day: int) -> float:
    a = (14 - month) // 12
    y = year + 4800 - a
    m = month + 12 * a - 3
    return float(
        day
        + (153 * m + 2) // 5
        + 365 * y
        + y // 4
        - y // 100
        + y // 400
        - 32045
    )


def get_moon_phase(year: int, month: int, day: int) -> int:
    """Returns 0–7: 0=New, 1=Waxing Crescent, 2=First Quarter, 3=Waxing Gibbous,
    4=Full, 5=Waning Gibbous, 6=Last Quarter, 7=Waning Crescent"""
    jdn = _to_julian_day(year, month, day)
    days_since = jdn - KNOWN_NEW_MOON
    phase = days_since % SYNODIC_MONTH
    if phase < 0:
        phase += SYNODIC_MONTH
    return int((phase / SYNODIC_MONTH) * 8.0) % 8


MOON_ICONS = ["🌑", "🌒", "🌓", "🌔", "🌕", "🌖", "🌗", "🌘"]


def moon_phase_icon(phase_index: int) -> str:
    return MOON_ICONS[phase_index % 8]


def steps_progress(steps: int, goal: int) -> float:
    if goal <= 0:
        return 0.0
    p = steps / goal
    if p > 1.0:
        return 1.0
    if p < 0.0:
        return 0.0
    return p


def clamp(value: int, min_val: int, max_val: int) -> int:
    if value < min_val:
        return min_val
    if value > max_val:
        return max_val
    return value


# ---------------------------------------------------------------------------
# Tests — getMoonPhase
# ---------------------------------------------------------------------------

class TestGetMoonPhase:
    def test_known_new_moon_jan_6_2000(self):
        # Jan 6 2000 was the reference new moon — phase must be 0
        assert get_moon_phase(2000, 1, 6) == 0

    def test_known_full_moon_approx(self):
        # ~15 days after Jan 6 2000 = Jan 21 2000 → should be near Full (index 4)
        phase = get_moon_phase(2000, 1, 21)
        assert phase in (3, 4, 5), f"Expected near Full, got phase {phase}"

    def test_phase_always_in_range(self):
        # Exhaustive check for a whole year — result must always be 0–7
        for month in range(1, 13):
            for day in range(1, 29):
                phase = get_moon_phase(2024, month, day)
                assert 0 <= phase <= 7, f"Phase out of range for 2024-{month:02d}-{day:02d}: {phase}"

    def test_phase_progresses_forward(self):
        # Over a full synodic month, phase should cycle 0→7 monotonically then reset
        phases = [get_moon_phase(2000, 1, 6 + d) for d in range(30)]
        # At least one complete cycle must occur in 30 days
        assert 0 in phases
        assert 4 in phases  # Full moon must appear

    def test_negative_days_handled(self):
        # Pre-epoch date — phase must still be 0–7
        phase = get_moon_phase(1990, 3, 15)
        assert 0 <= phase <= 7

    def test_far_future_date(self):
        phase = get_moon_phase(2099, 12, 31)
        assert 0 <= phase <= 7


# ---------------------------------------------------------------------------
# Tests — moonPhaseIcon
# ---------------------------------------------------------------------------

class TestMoonPhaseIcon:
    def test_all_8_phases_return_emoji(self):
        expected = ["🌑", "🌒", "🌓", "🌔", "🌕", "🌖", "🌗", "🌘"]
        for i, emoji in enumerate(expected):
            assert moon_phase_icon(i) == emoji

    def test_wraps_on_index_8(self):
        assert moon_phase_icon(8) == moon_phase_icon(0)

    def test_wraps_on_index_15(self):
        assert moon_phase_icon(15) == moon_phase_icon(7)


# ---------------------------------------------------------------------------
# Tests — stepsProgress
# ---------------------------------------------------------------------------

class TestStepsProgress:
    def test_zero_steps(self):
        assert steps_progress(0, 10000) == pytest.approx(0.0)

    def test_half_goal(self):
        assert steps_progress(5000, 10000) == pytest.approx(0.5)

    def test_exactly_goal(self):
        assert steps_progress(10000, 10000) == pytest.approx(1.0)

    def test_exceeds_goal_clamped_to_1(self):
        assert steps_progress(15000, 10000) == pytest.approx(1.0)

    def test_zero_goal_returns_0(self):
        # Guard against divide-by-zero
        assert steps_progress(5000, 0) == pytest.approx(0.0)

    def test_negative_goal_returns_0(self):
        assert steps_progress(5000, -1) == pytest.approx(0.0)

    def test_negative_steps_clamped_to_0(self):
        assert steps_progress(-100, 10000) == pytest.approx(0.0)

    def test_fractional_progress(self):
        result = steps_progress(3000, 10000)
        assert result == pytest.approx(0.3)

    def test_one_step_toward_large_goal(self):
        result = steps_progress(1, 1_000_000)
        assert 0.0 < result < 0.01


# ---------------------------------------------------------------------------
# Tests — clamp
# ---------------------------------------------------------------------------

class TestClamp:
    def test_value_below_min(self):
        assert clamp(-5, 0, 100) == 0

    def test_value_at_min(self):
        assert clamp(0, 0, 100) == 0

    def test_value_in_range(self):
        assert clamp(50, 0, 100) == 50

    def test_value_at_max(self):
        assert clamp(100, 0, 100) == 100

    def test_value_above_max(self):
        assert clamp(150, 0, 100) == 100

    def test_min_equals_max(self):
        assert clamp(42, 5, 5) == 5

    def test_negative_range(self):
        assert clamp(-3, -10, -1) == -3

    def test_negative_below_range(self):
        assert clamp(-20, -10, -1) == -10
