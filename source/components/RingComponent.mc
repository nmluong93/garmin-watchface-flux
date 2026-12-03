// Purpose: Stateless renderer for the progress arc/ring showing step goal completion.
// CLAUDE.md ref: Section 2.1 — Stateless; receives SensorSnapshot, draws, returns.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class RingComponent {

    private const RING_RADIUS      = 100;
    private const RING_WIDTH       = 6;
    private const START_ANGLE_DEG  = -90;  // Top of watch
    private const FULL_ARC_DEG    = 360;

    function initialize() {}

    // Draw a step-progress arc around the edge of the watch face.
    // Progress is clamped to [0.0, 1.0] — no overflow on goal exceeded.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        var progress = _clampProgress(snapshot.steps, snapshot.stepsGoal);
        var arcDeg   = (FULL_ARC_DEG * progress).toNumber();

        // Background ring (dim)
        dc.setColor(0x333333, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(RING_WIDTH);
        dc.drawArc(cx, cy, RING_RADIUS, Graphics.ARC_CLOCKWISE, START_ANGLE_DEG, START_ANGLE_DEG - 360);

        if (arcDeg > 0) {
            // Progress ring (accent color based on % complete)
            var color = _progressColor(progress);
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, RING_RADIUS, Graphics.ARC_CLOCKWISE,
                       START_ANGLE_DEG, START_ANGLE_DEG - arcDeg);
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
