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


# ---------------------------------------------------------------------------
# Side gauge fields (data fields 5 and 6) — RingComponent.hasGauge / getProgress
# ---------------------------------------------------------------------------

import os
import re

from mc_paths import face_dir

RING_SRC = open(os.path.join(face_dir("flux"), "source", "RingComponent.mc"),
                encoding="utf-8").read()


def _cases(function):
    start = RING_SRC.index(f"static function {function}(")
    end = RING_SRC.index("\n    }\n", start)
    return set(re.findall(r"case (FIELD_\w+):", RING_SRC[start:end]))


def gauge_progress(field, s):
    """Port of RingComponent.getProgress."""
    if field == "FIELD_HEART_RATE":
        return clamp_progress(s["heartRate"] - 40, 160) if s["heartRate"] > 0 else 0.0
    if field in ("FIELD_BODY_BATTERY", "FIELD_STRESS", "FIELD_BATTERY"):
        key = {"FIELD_BODY_BATTERY": "bodyBattery", "FIELD_STRESS": "stress",
               "FIELD_BATTERY": "batteryPercent"}[field]
        return clamp_progress(s[key], 100)
    if field in ("FIELD_STEPS", "FIELD_STEPS_GOAL"):
        return clamp_progress(s["steps"], s["stepsGoal"])
    if field == "FIELD_ACTIVE_GOAL":
        return clamp_progress(s["activeMinutes"], s["activeMinutesWeekGoal"])
    if field == "FIELD_MOVE_BAR":
        return clamp_progress(s["moveBarLevel"], 5)
    return 0.0


GAUGE_FIELDS = {"FIELD_HEART_RATE", "FIELD_BODY_BATTERY", "FIELD_STRESS", "FIELD_BATTERY",
                "FIELD_STEPS", "FIELD_STEPS_GOAL", "FIELD_ACTIVE_GOAL", "FIELD_MOVE_BAR"}


class TestGaugeFields:
    def test_every_gauge_field_has_a_progress(self):
        assert _cases("hasGauge") == GAUGE_FIELDS
        assert _cases("getProgress") == GAUGE_FIELDS

    def test_arcs_only_for_gauge_fields(self):
        # RingComponent.draw guards each side with hasGauge (None and text fields: no arc).
        start = RING_SRC.index("function draw(")
        body = RING_SRC[start:RING_SRC.index("\n    }\n", start)]
        assert "hasGauge(leftField)" in body and "hasGauge(rightField)" in body

    SNAP = {"heartRate": 120, "bodyBattery": 75, "stress": 30, "batteryPercent": 50,
            "steps": 15000, "stepsGoal": 10000, "activeMinutes": 75,
            "activeMinutesWeekGoal": 150, "moveBarLevel": 2}

    def test_progress_values(self):
        s = self.SNAP
        assert gauge_progress("FIELD_HEART_RATE", s) == pytest.approx(0.5)
        assert gauge_progress("FIELD_BODY_BATTERY", s) == pytest.approx(0.75)
        assert gauge_progress("FIELD_STRESS", s) == pytest.approx(0.3)
        assert gauge_progress("FIELD_STEPS", s) == pytest.approx(1.0)
        assert gauge_progress("FIELD_ACTIVE_GOAL", s) == pytest.approx(0.5)
        assert gauge_progress("FIELD_MOVE_BAR", s) == pytest.approx(0.4)

    def test_no_data_is_empty(self):
        s = {k: -1 for k in self.SNAP}
        s["stepsGoal"] = 0
        s["activeMinutesWeekGoal"] = 0
        for f in GAUGE_FIELDS:
            assert gauge_progress(f, s) == 0.0, f
