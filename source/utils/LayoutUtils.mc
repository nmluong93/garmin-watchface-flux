// Purpose: Scales the 208 px design layout to any screen size and checks screen bounds.
// CLAUDE.md ref: Section 2.1 — Stateless utility. Everything is derived from the dc size,
// so components stay stateless and nothing is cached between draws.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class LayoutUtils {

    // The layout offsets in the components are designed for a 208x208 round screen
    // (Forerunner 55) and scaled from there.
    static const DESIGN_SIZE = 208;

    // Smallest side of the screen in pixels; the layout is scaled to fit it.
    // Input: dc of the screen (or a screen-sized bitmap). Output: pixels.
    static function getScreenSize(dc as Dc) as Number {
        var width  = dc.getWidth();
        var height = dc.getHeight();
        return (width < height) ? width : height;
    }

    // Scale a length or offset from the 208 px design to this screen.
    // Input: dc and a design value in pixels (may be negative). Output: screen pixels.
    static function scale(dc as Dc, designValue as Number) as Number {
        return designValue * getScreenSize(dc) / DESIGN_SIZE;
    }

    // Whole-number zoom for the line-art icons, so they stay crisp: 1 up to about 310 px
    // screens, 2 on the 360-466 px AMOLED screens. Input: dc. Output: 1 or more.
    static function getIconScale(dc as Dc) as Number {
        var zoom = (getScreenSize(dc) + DESIGN_SIZE / 2) / DESIGN_SIZE;
        return (zoom < 1) ? 1 : zoom;
    }

    // The round sub-display of Instinct-style watches as [x, y, w, h], or null on watches
    // without one. Allocates: call once (FluxView.onLayout), never in the draw path.
    static function getSubscreen() as [Number, Number, Number, Number]? {
        if (WatchUi has :getSubscreen) {
            var box = WatchUi.getSubscreen();
            if (box != null) {
                return [box.x, box.y, box.width, box.height];
            }
        }
        return null;
    }

    // True when the box [x, y, w, h] is fully visible on a screen of the given size.
    // Round screens: all four corners inside the circle. Other shapes: inside the rectangle.
    // Inputs: the box, the screen size and whether the screen is round. Output: Boolean.
    static function isBoxOnScreen(
        x as Number, y as Number, w as Number, h as Number,
        screenWidth as Number, screenHeight as Number, isRound as Boolean
    ) as Boolean {
        if (x < 0 || y < 0 || x + w > screenWidth || y + h > screenHeight) {
            return false;
        }
        if (!isRound) {
            return true;
        }
        var cx = screenWidth / 2;
        var cy = screenHeight / 2;
        var r  = (screenWidth < screenHeight) ? cx : cy;
        return _isInCircle(x, y, cx, cy, r) && _isInCircle(x + w, y, cx, cy, r)
            && _isInCircle(x, y + h, cx, cy, r) && _isInCircle(x + w, y + h, cx, cy, r);
    }

    private static function _isInCircle(
        x as Number, y as Number, cx as Number, cy as Number, r as Number
    ) as Boolean {
        var dx = x - cx;
        var dy = y - cy;
        return dx * dx + dy * dy <= r * r;
    }
}
