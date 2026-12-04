// Purpose: Stateless renderer for the small side gauges (heart rate, body battery).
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

    // Draw two small side gauges hugging the HR and body-battery values below the time:
    // left gauge opens to the right "(", right gauge opens to the left ")".
    // Progress is clamped to [0.0, 1.0] — no overflow.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var gy   = cy + LayoutUtils.scale(dc, MetricsComponent.ROW_LOWER);
        var colX = LayoutUtils.scale(dc, MetricsComponent.COL_X);

        // Heart rate: 40..200 bpm mapped to 0..1
        var hrProgress = (snapshot.heartRate > 0)
            ? _clampProgress(snapshot.heartRate - 40, 160) : 0.0f;
        _drawGauge(dc, cx - colX, gy, 180, hrProgress, GAUGE_COLOR);

        // Body battery: 0..100
        var bbProgress = (snapshot.bodyBattery >= 0)
            ? _clampProgress(snapshot.bodyBattery, 100) : 0.0f;
        _drawGauge(dc, cx + colX, gy, 0, bbProgress, GAUGE_COLOR);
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

    // Clamp progress to [0.0, 1.0]. Guard against zero goal.
    private function _clampProgress(steps as Number, goal as Number) as Float {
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
