// Purpose: Reusable drawing primitives shared across components.
// CLAUDE.md ref: Section 2.1 — Stateless utility. No data reads, no state.

import Toybox.Graphics;
import Toybox.Lang;

class DrawUtils {

    // Draw centered text at (x, y).
    static function drawCentered(
        dc as Dc, x as Number, y as Number,
        font as Graphics.FontType, text as String, color as Number
    ) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Draw an arc progress indicator.
    // startDeg: start angle in degrees (0 = right, 90 = bottom, -90 = top)
    // sweepDeg: how many degrees to fill (0–360)
    static function drawArcProgress(
        dc as Dc, cx as Number, cy as Number, radius as Number,
        penWidth as Number, bgColor as Number, fgColor as Number,
        startDeg as Number, sweepDeg as Number
    ) as Void {
        dc.setPenWidth(penWidth);
        // Background track
        dc.setColor(bgColor, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, startDeg, startDeg - 360);
        // Foreground progress
        if (sweepDeg > 0) {
            dc.setColor(fgColor, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, startDeg, startDeg - sweepDeg);
        }
    }

    // Draw a small label + value pair stacked vertically.
    static function drawLabelValue(
        dc as Dc, x as Number, y as Number,
        label as String, value as String,
        labelColor as Number, valueColor as Number
    ) as Void {
        dc.setColor(labelColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(valueColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + 14, Graphics.FONT_TINY, value, Graphics.TEXT_JUSTIFY_CENTER);
    }
}
