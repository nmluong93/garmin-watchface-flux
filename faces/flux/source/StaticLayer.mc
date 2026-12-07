// Purpose: Draws the Flux static art (a hairline 60-minute ring at the bezel); FluxFace caches
// it as a Bitmap.
// CLAUDE.md ref: Section 2.1 — StaticLayer drawn ONCE into the cache, never reads live data.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class StaticLayer {

    // Ring size in 208 px design units (scaled with LayoutUtils). The ring sits right at the
    // edge of the screen so the time and fields can use the rest of it.
    public static const RING_MARGIN = 1;   // gap between the screen edge and the ticks
    public static const TICK_MINUTE = 3;   // minute tick length
    public static const TICK_HOUR   = 7;   // hour tick length (every 5 minutes)
    public static const PEN_HOUR    = 2;   // hour tick pen width (minute ticks are 1 design px)

    // Draw 60 minute ticks around the edge: hairlines (1 design px), the 12 hour ticks longer and
    // thicker. Stateless: called once into the cached bitmap (BaseFace).
    // Inputs: dc, screen width/height, accent colour. Output: none.
    static function draw(dc as Dc, width as Number, height as Number, accent as Number) as Void {
        var cx       = width / 2;
        var cy       = height / 2;
        var outer    = LayoutUtils.getScreenSize(dc) / 2 - LayoutUtils.scale(dc, RING_MARGIN);
        var minute   = LayoutUtils.scale(dc, TICK_MINUTE);
        var hour     = LayoutUtils.scale(dc, TICK_HOUR);
        var hourPen  = LayoutUtils.scale(dc, PEN_HOUR);
        if (hourPen < 2) { hourPen = 2; }
        if (minute < 2) { minute = 2; }
        var minutePen = LayoutUtils.scale(dc, 1);
        if (minutePen < 1) { minutePen = 1; }
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 60; i++) {
            var isHour = i % 5 == 0;
            var len    = isHour ? hour : minute;
            var angle  = i * Math.PI / 30.0;
            var sinA   = Math.sin(angle);
            var cosA   = Math.cos(angle);
            dc.setPenWidth(isHour ? hourPen : minutePen);
            dc.drawLine(
                cx + (outer * sinA).toNumber(), cy - (outer * cosA).toNumber(),
                cx + ((outer - len) * sinA).toNumber(), cy - ((outer - len) * cosA).toNumber()
            );
        }
        dc.setPenWidth(1);
    }

    // Radius in pixels inside which nothing touches the ring (inner end of the hour ticks).
    // Input: dc of the screen. Output: pixels from the screen centre.
    static function getClearRadius(dc as Dc) as Number {
        return LayoutUtils.getScreenSize(dc) / 2 - LayoutUtils.scale(dc, RING_MARGIN)
            - LayoutUtils.scale(dc, TICK_HOUR);
    }
}
