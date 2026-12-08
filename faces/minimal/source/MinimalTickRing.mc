// Purpose: Stateless renderer for the Minimal face's 12-tick ring (accent tick at 12).
// CLAUDE.md ref: Section 2.1 — static art; MinimalFace caches it as a bitmap where it can.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class MinimalTickRing {

    // Draw the 12 hour ticks: 12/3/6/9 longer, the 12 o'clock tick in the accent colour,
    // the rest dark grey, all at least 2 px wide. Ticks under a sub-display (Instinct) are
    // skipped. With shortBottom the 6 o'clock tick has the hour length, to leave room for
    // the bottom data field.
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
        var hour    = LayoutUtils.scale(dc, MinimalLayout.TICK_HOUR);
        var quarter = LayoutUtils.scale(dc, MinimalLayout.TICK_QUARTER);
        var pen     = LayoutUtils.scale(dc, MinimalLayout.TICK_PEN);
        dc.setPenWidth((pen < 2) ? 2 : pen);
        for (var i = 0; i < 12; i++) {
            var len = (i % 3 == 0) ? quarter : hour;
            if (i == 6 && shortBottom) { len = hour; }
            var angle = i * Math.PI / 6.0;
            var sinA  = Math.sin(angle);
            var cosA  = Math.cos(angle);
            var x1 = cx + (outer * sinA).toNumber();
            var y1 = cy - (outer * cosA).toNumber();
            if (subscreen != null && _isInBox(x1, y1, subscreen)) { continue; }
            dc.setColor((i == 0) ? accent : MinimalLayout.COLOR_TICK, Graphics.COLOR_TRANSPARENT);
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
