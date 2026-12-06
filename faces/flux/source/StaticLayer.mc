// Purpose: Draws the Flux static art (12 accent hour ticks); FluxFace caches it as a Bitmap.
// CLAUDE.md ref: Section 2.1 — StaticLayer drawn ONCE into the cache, never reads live data.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class StaticLayer {

    // Draw 12 hour tick marks around the edge; 12/3/6/9 are longer. Stateless: called
    // once into the cached bitmap (BaseFace). Inputs: dc, screen width/height, accent.
    static function draw(dc as Dc, width as Number, height as Number, accent as Number) as Void {
        var cx        = width / 2;
        var cy        = height / 2;
        var outer     = LayoutUtils.getScreenSize(dc) / 2 - LayoutUtils.scale(dc, 6);
        var longTick  = LayoutUtils.scale(dc, 12);
        var shortTick = LayoutUtils.scale(dc, 7);
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(LayoutUtils.scale(dc, 3));
        for (var i = 0; i < 12; i++) {
            var len   = (i % 3 == 0) ? longTick : shortTick;
            var angle = i * Math.PI / 6.0;
            var sinA  = Math.sin(angle);
            var cosA  = Math.cos(angle);
            dc.drawLine(
                cx + (outer * sinA).toNumber(), cy - (outer * cosA).toNumber(),
                cx + ((outer - len) * sinA).toNumber(), cy - ((outer - len) * cosA).toNumber()
            );
        }
        dc.setPenWidth(1);
    }
}
