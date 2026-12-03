// Purpose: Renders static UI elements (ring background, separators, icons) once and caches as Bitmap.
// CLAUDE.md ref: Section 2.1 — StaticLayer drawn ONCE, never reads live data.

import Toybox.Graphics;
import Toybox.Lang;

class StaticLayer {

    private var _width    as Number;
    private var _height   as Number;
    private var _settings as SettingsManager;
    private var _cache    as Graphics.BufferedBitmap?;
    private var _dirty    as Boolean = true;

    // Constructor: dimensions passed in to avoid reading dc in draw methods.
    function initialize(width as Number, height as Number, settings as SettingsManager) {
        _width    = width;
        _height   = height;
        _settings = settings;
    }

    // Render all static elements into the internal bitmap cache.
    // Call once in onLayout, and again only when settings change.
    function render(dc as Dc) as Void {
        // Allocate offscreen bitmap
        _cache = Graphics.createBufferedBitmap({
            :width  => _width,
            :height => _height
        }).get() as Graphics.BufferedBitmap;

        var bdc = (_cache as Graphics.BufferedBitmap).getDc();
        bdc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_BLACK);
        bdc.clear();

        _drawRingBackground(bdc);
        _drawSeparators(bdc);

        _dirty = false;
    }

    // Draw the cached bitmap onto the main dc. Fast — no computation.
    // CLAUDE.md Section 4.1: static layer is always a bitmap blit.
    function drawCached(dc as Dc) as Void {
        if (_dirty || _cache == null) {
            render(dc);
        }
        dc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawBitmap(0, 0, _cache as Graphics.BufferedBitmap);
    }

    // Mark cache as stale — will re-render on next drawCached call.
    function invalidate() as Void {
        _dirty = true;
    }

    // Release the cached bitmap to free memory.
    // CLAUDE.md Section 4.3: release in onHide via FluxView.
    function release() as Void {
        _cache = null;
        _dirty = true;
    }

    // -------------------------------------------------------------------------
    // Private draw helpers
    // -------------------------------------------------------------------------

    // Draw the decorative ring/arc around the watch face edge.
    private function _drawRingBackground(dc as Dc) as Void {
        var cx     = _width / 2;
        var cy     = _height / 2;
        var radius = (_width / 2) - 8;
        var color  = _settings.getAccentColor();

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawCircle(cx, cy, radius);
    }

    // Draw subtle separator lines between data field regions.
    private function _drawSeparators(dc as Dc) as Void {
        var cx = _width / 2;
        dc.setColor(0x333333, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        // Horizontal separator below time
        dc.drawLine(cx - 60, (_height / 2) + 35, cx + 60, (_height / 2) + 35);
    }
}
