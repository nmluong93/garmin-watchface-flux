// Purpose: Test-only helper that gives simulator tests a screen-sized bitmap to draw into.
// Stripped from non-test builds.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

(:test)
class TestCanvas {

    // Heap kept free for the test itself when the bitmap lives on the app heap (API 3.x).
    static const HEAP_RESERVE = 16384;

    // Screen-sized bitmap at the screen's own colour depth: anti-aliased fonts (AMOLED,
    // LCD and newer MIP watches) can't be drawn into a paletted bitmap. API 4+ watches
    // allocate it in the graphics pool. On API 3.x it uses the app heap, so a watch
    // without room for it (about 1 byte per pixel) gets a 4-colour paletted bitmap;
    // those small-heap watches draw plain fonts. Output: the bitmap (keep it referenced).
    static function create() as Graphics.BufferedBitmap {
        var settings = System.getDeviceSettings();
        var width    = settings.screenWidth;
        var height   = settings.screenHeight;
        if (Graphics has :createBufferedBitmap) {
            return DrawUtils.createBitmap({:width => width, :height => height});
        }
        if (System.getSystemStats().freeMemory > width * height + HEAP_RESERVE) {
            return new Graphics.BufferedBitmap({:width => width, :height => height});
        }
        return new Graphics.BufferedBitmap({
            :width   => width,
            :height  => height,
            :palette => [Graphics.COLOR_BLACK, Graphics.COLOR_WHITE,
                         Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLUE]
        });
    }
}
