"""
Tests for RingComponent.mc logic — progress clamping, color thresholds.
These mirror the private helper methods in RingComponent exactly.

Reference: source/components/RingComponent.mc
"""
import pytest


# ---------------------------------------------------------------------------
# RingComponent helpers — ported from Monkey C
# Keep in sync with source/components/RingComponent.mc
# ---------------------------------------------------------------------------

def clamp_progress(steps: int, goal: int) -> float:
    """_clampProgress: normalize steps/goal to [0.0, 1.0]."""
    if goal <= 0:
        return 0.0
    p = steps / goal
    if p > 1.0:
        return 1.0
    if p < 0.0:
        return 0.0
    return p


def progress_color(progress: float) -> int:
    """_progressColor: dim blue → blue → gold as progress increases."""
    if progress >= 1.0:
        return 0xFFD700  # Gold: goal reached
    if progress >= 0.5:
        return 0x00BFFF  # Blue: on track
    return 0x006080      # Dim blue: early progress


# ---------------------------------------------------------------------------
# Tests — _clampProgress
# ---------------------------------------------------------------------------

class TestClampProgress:
    def test_zero_steps(self):
        assert clamp_progress(0, 10000) == pytest.approx(0.0)

    def test_half_goal(self):
        assert clamp_progress(5000, 10000) == pytest.approx(0.5)

    def test_exactly_at_goal(self):
        assert clamp_progress(10000, 10000) == pytest.approx(1.0)

    def test_exceeds_goal_clamped(self):
        assert clamp_progress(20000, 10000) == pytest.approx(1.0)

    def test_negative_steps_clamped_to_0(self):
        assert clamp_progress(-100, 10000) == pytest.approx(0.0)

    def test_zero_goal_returns_0(self):
        assert clamp_progress(5000, 0) == pytest.approx(0.0)

    def test_negative_goal_returns_0(self):
        assert clamp_progress(5000, -1) == pytest.approx(0.0)

    def test_1_step_of_10000(self):
        result = clamp_progress(1, 10000)
        assert 0 < result < 0.01

    def test_fr55_typical_goal(self):
        # FR55 users typically have 7500 step default goal
        assert clamp_progress(3750, 7500) == pytest.approx(0.5)

    def test_fr55_goal_exceeded(self):
        assert clamp_progress(10000, 7500) == pytest.approx(1.0)


# ---------------------------------------------------------------------------
# Tests — _progressColor
# ---------------------------------------------------------------------------

class TestProgressColor:
    def test_0_pct_dim_blue(self):
        assert progress_color(0.0) == 0x006080

    def test_49_pct_dim_blue(self):
        assert progress_color(0.49) == 0x006080

    def test_50_pct_exactly_blue(self):
        assert progress_color(0.5) == 0x00BFFF

    def test_75_pct_blue(self):
        assert progress_color(0.75) == 0x00BFFF

    def test_99_pct_blue(self):
        assert progress_color(0.99) == 0x00BFFF

    def test_100_pct_gold(self):
        assert progress_color(1.0) == 0xFFD700

    def test_over_100_pct_gold(self):
        # Should never happen due to clamp, but guard against it
        assert progress_color(1.5) == 0xFFD700

    def test_color_boundaries_are_correct(self):
        # Verify exact transition points as defined in RingComponent
        assert progress_color(0.4999) == 0x006080
        assert progress_color(0.5000) == 0x00BFFF
        assert progress_color(0.9999) == 0x00BFFF
        assert progress_color(1.0000) == 0xFFD700


# ---------------------------------------------------------------------------
# Integration — combined progress + color (arc rendering path)
# ---------------------------------------------------------------------------

class TestProgressToArcDegrees:
    """Verify the arc angle calculation used in RingComponent.draw()."""

    FULL_ARC_DEG = 360

    def arc_degrees(self, steps: int, goal: int) -> int:
        return int(self.FULL_ARC_DEG * clamp_progress(steps, goal))

    def test_no_steps_no_arc(self):
        assert self.arc_degrees(0, 10000) == 0

    def test_full_goal_full_arc(self):
        assert self.arc_degrees(10000, 10000) == 360

    def test_half_goal_half_arc(self):
        assert self.arc_degrees(5000, 10000) == 180

    def test_quarter_goal_quarter_arc(self):
        assert self.arc_degrees(2500, 10000) == 90

    def test_exceeds_goal_capped_at_360(self):
        assert self.arc_degrees(20000, 10000) == 360
