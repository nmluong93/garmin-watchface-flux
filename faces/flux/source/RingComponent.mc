// Purpose: Stateless renderer for the small side gauges (data fields 5 and 6).
// CLAUDE.md ref: Section 2.1 — Stateless; receives SensorSnapshot, draws, returns.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class RingComponent {

    // Gauge size in 208 px design units (scaled with LayoutUtils).
    public static const GAUGE_RADIUS = 14;
    public static const GAUGE_WIDTH  = 3;
    private const GAUGE_SPAN   = 100;  // degrees of arc per gauge
    private const GAUGE_COLOR  = 0x00BFFF;  // same cyan as the default accent / ticks

    function initialize() {}

    // Draw the two small side gauges hugging the gauge field values below the time:
    // left gauge (field 5) opens to the right "(", right gauge (field 6) opens to the left ")".
    // A gauge is drawn only for a field with a progress (hasGauge); other fields are shown
    // as plain text by MetricsComponent, and None leaves the place empty.
    // Inputs: dc, snapshot, the left and right gauge field ids. Output: none.
    function draw(
        dc as Dc, snapshot as SensorSnapshot, leftField as Number, rightField as Number
    ) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var gy   = cy + LayoutUtils.scale(dc, MetricsComponent.ROW_LOWER);
        var colX = LayoutUtils.scale(dc, MetricsComponent.COL_X);
        if (hasGauge(leftField)) {
            _drawGauge(dc, cx - colX, gy, 180, getProgress(leftField, snapshot), GAUGE_COLOR);
        }
        if (hasGauge(rightField)) {
            _drawGauge(dc, cx + colX, gy, 0, getProgress(rightField, snapshot), GAUGE_COLOR);
        }
    }

    // Whether a field is shown as a gauge (arc + number) rather than as icon + text.
    // Input: field id. Output: Boolean.
    static function hasGauge(field as Number) as Boolean {
        switch (field) {
            case FIELD_HEART_RATE:
            case FIELD_BODY_BATTERY:
            case FIELD_STRESS:
            case FIELD_BATTERY:
            case FIELD_STEPS:
            case FIELD_STEPS_GOAL:
            case FIELD_ACTIVE_GOAL:
            case FIELD_MOVE_BAR:
                return true;
        }
        return false;
    }

    // Fill of a gauge field in [0.0, 1.0]; 0.0 without data or for a field without a gauge.
    // Heart rate maps 40..200 bpm; levels (body battery, stress, battery) 0..100; goals
    // value / goal; the move bar its level 0..5. Inputs: field id, snapshot. Output: Float.
    static function getProgress(field as Number, snapshot as SensorSnapshot) as Float {
        switch (field) {
            case FIELD_HEART_RATE:
                return (snapshot.heartRate > 0)
                    ? _clampProgress(snapshot.heartRate - 40, 160) : 0.0f;
            case FIELD_BODY_BATTERY:
                return _clampProgress(snapshot.bodyBattery, 100);
            case FIELD_STRESS:
                return _clampProgress(snapshot.stress, 100);
            case FIELD_BATTERY:
                return _clampProgress(snapshot.batteryPercent, 100);
            case FIELD_STEPS:
            case FIELD_STEPS_GOAL:
                return _clampProgress(snapshot.steps, snapshot.stepsGoal);
            case FIELD_ACTIVE_GOAL:
                return _clampProgress(snapshot.activeMinutes, snapshot.activeMinutesWeekGoal);
            case FIELD_MOVE_BAR:
                return _clampProgress(snapshot.moveBarLevel, 5);
        }
        return 0.0f;
    }

    // Arc of GAUGE_SPAN degrees centred on `midDeg` (0 = 3 o'clock, 180 = 9 o'clock),
    // dim track plus a filled part proportional to `progress`, filling bottom-up.
    private function _drawGauge(
        dc as Dc, x as Number, y as Number, midDeg as Number, progress as Float, color as Number
    ) as Void {
        var half  = GAUGE_SPAN / 2;
        var start = (midDeg == 180) ? midDeg + half : midDeg - half;  // bottom end
        var fill  = (GAUGE_SPAN * progress).toNumber();
        var dir   = (midDeg == 180) ? Graphics.ARC_CLOCKWISE : Graphics.ARC_COUNTER_CLOCKWISE;
        var end   = (midDeg == 180) ? start - GAUGE_SPAN : start + GAUGE_SPAN;

        var radius = LayoutUtils.scale(dc, GAUGE_RADIUS);
        dc.setPenWidth(LayoutUtils.scale(dc, GAUGE_WIDTH));
        dc.setColor(Graphics.COLOR_BLUE, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(x, y, radius, dir, start, end);
        if (fill > 0) {
            var fillEnd = (midDeg == 180) ? start - fill : start + fill;
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(x, y, radius, dir, start, fillEnd);
        }
    }

    // -------------------------------------------------------------------------
    // Private helpers
    // -------------------------------------------------------------------------

    // Clamp progress to [0.0, 1.0]. Guard against zero goal; negative (no data) gives 0.
    private static function _clampProgress(steps as Number, goal as Number) as Float {
        if (goal <= 0) { return 0.0f; }
        var p = steps.toFloat() / goal.toFloat();
        return (p > 1.0f) ? 1.0f : (p < 0.0f) ? 0.0f : p;
    }

    // Color shifts from grey → accent → gold as progress increases.
    private function _progressColor(progress as Float) as Number {
        if (progress >= 1.0f) { return 0xFFD700; } // Gold: goal reached
        if (progress >= 0.5f) { return 0x00BFFF; } // Blue: on track
        return 0x006080;                             // Dim blue: early progress
    }
}
