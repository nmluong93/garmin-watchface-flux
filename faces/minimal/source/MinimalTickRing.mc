// Purpose: Stateless renderer for the Minimal face's 60-tick ring (accent on the right half).
// CLAUDE.md ref: Section 2.1 — static art; MinimalFace caches it as a bitmap where it can.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class MinimalTickRing {

    // Draw the 60 ticks: 12/3/6/9 longest, hours medium, minutes short. Ticks from 12 to 6
    // o'clock (clockwise) in the accent colour, the left half grey. Ticks under a
    // sub-display (Instinct) are skipped. With shortBottom the 6 o'clock tick has the hour
    // length, to leave room for the bottom data field.
    // Inputs: dc, screen width and height, sub-display box or null, accent colour,
    // shortBottom. Output: none.
    static function draw(
        dc as Dc, width as Number, height as Number,
        subscreen as [Number, Number, Number, Number]?, accent as Number,
        shortBottom as Boolean
    ) as Void {
        var cx      = width / 2;
        var cy      = height / 2;
        var outer   = LayoutUtils.getScreenSize(dc) / 2
            - LayoutUtils.scale(dc, MinimalLayout.TICK_MARGIN);
        var minor   = LayoutUtils.scale(dc, MinimalLayout.TICK_MINOR);
        var hour    = LayoutUtils.scale(dc, MinimalLayout.TICK_HOUR);
        var quarter = LayoutUtils.scale(dc, MinimalLayout.TICK_QUARTER);
        var thin    = LayoutUtils.scale(dc, 1);
        var thick   = LayoutUtils.scale(dc, 3);
        thin  = (thin < 1) ? 1 : thin;
        thick = (thick < 2) ? 2 : thick;
        for (var i = 0; i < 60; i++) {
            var isQuarter = (i % 15 == 0);
            var isHour    = (i % 5 == 0);
            var right     = (i <= 30);
            var len   = isQuarter ? quarter : (isHour ? hour : minor);
            if (i == 30 && shortBottom) { len = hour; }
            var angle = i * Math.PI / 30.0;
            var sinA  = Math.sin(angle);
            var cosA  = Math.cos(angle);
            var x1 = cx + (outer * sinA).toNumber();
            var y1 = cy - (outer * cosA).toNumber();
            if (subscreen != null && _isInBox(x1, y1, subscreen)) { continue; }
            var color;
            if (isHour) {
                color = right ? accent : MinimalLayout.COLOR_TICK;
                if (i == 45) { color = Graphics.COLOR_WHITE; }
            } else {
                color = right ? accent : MinimalLayout.COLOR_TICK_DIM;
            }
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(isHour ? thick : thin);
            dc.drawLine(x1, y1,
                cx + ((outer - len) * sinA).toNumber(), cy - ((outer - len) * cosA).toNumber());
        }
    }

    private static function _isInBox(
        x as Number, y as Number, box as [Number, Number, Number, Number]
    ) as Boolean {
        return x >= box[0] && x <= box[0] + box[2] && y >= box[1] && y <= box[1] + box[3];
    }
}
