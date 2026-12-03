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
        // Allocate offscreen bitmap. createBufferedBitmap() is API 4.0+; Forerunner 55
        // is API 3.4, so fall back to the BufferedBitmap constructor there.
        // A small palette keeps the bitmap at a few bits per pixel so it fits the
        // watch face memory limit on API 3.x, where bitmaps use app heap.
        var options = {
            :width   => _width,
            :height  => _height,
            :palette => [
                Graphics.COLOR_BLACK,
                0x333333,
                _settings.getAccentColor(),
                Graphics.COLOR_WHITE
            ]
        };
        if (Graphics has :createBufferedBitmap) {
            _cache = Graphics.createBufferedBitmap(options).get() as Graphics.BufferedBitmap;
        } else {
            _cache = new Graphics.BufferedBitmap(options);
        }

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
        var radius = (_width / 2) - 12;  // just inside the step-progress ring
        var color  = _settings.getAccentColor();

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawCircle(cx, cy, radius);
    }

    // Draw a short separator between the date and the lower data fields.
    private function _drawSeparators(dc as Dc) as Void {
        var cx = _width / 2;
        var cy = _height / 2;
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawLine(cx - 50, cy + 32, cx + 50, cy + 32);
    }
}
