// Purpose: Renders static UI elements (ring background, separators, icons) once and caches as Bitmap.
// CLAUDE.md ref: Section 2.1 — StaticLayer drawn ONCE, never reads live data.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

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

    // Draw 12 hour tick marks around the edge; 12/3/6/9 are longer.
    // Pure trigonometry, done once into the cached bitmap.
    private function _drawRingBackground(dc as Dc) as Void {
        var cx        = _width / 2;
        var cy        = _height / 2;
        var outer     = LayoutUtils.getScreenSize(dc) / 2 - LayoutUtils.scale(dc, 6);
        var longTick  = LayoutUtils.scale(dc, 12);
        var shortTick = LayoutUtils.scale(dc, 7);
        dc.setColor(_settings.getAccentColor(), Graphics.COLOR_TRANSPARENT);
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
    }

    // No separators in this style; kept as an extension point for themes.
    private function _drawSeparators(dc as Dc) as Void {
    }
}
