// Purpose: Reusable drawing primitives shared across components.
// CLAUDE.md ref: Section 2.1 — Stateless utility. No data reads, no state.

import Toybox.Graphics;
import Toybox.Lang;

class DrawUtils {

    // Create an offscreen bitmap. createBufferedBitmap() is API 4.0+ (graphics pool) and
    // the BufferedBitmap constructor is gone there; API 3.x watches only have the
    // constructor (app heap). Input: BufferedBitmap options. Output: the bitmap.
    static function createBitmap(options as {
        :width as Number, :height as Number, :palette as Array<ColorType>
    }) as Graphics.BufferedBitmap {
        if (Graphics has :createBufferedBitmap) {
            return Graphics.createBufferedBitmap(options).get() as Graphics.BufferedBitmap;
        }
        return new Graphics.BufferedBitmap(options);
    }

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

    // -------------------------------------------------------------------------
    // Tiny line-art icons (about 10x10 px at 208 px, zoomed on bigger screens).
    // FREE CONSTRAINT: no icon fonts or image assets — plain dc drawing calls.
    // -------------------------------------------------------------------------
    static const ICON_NONE     = 0;
    static const ICON_BATTERY  = 1;
    static const ICON_DISTANCE = 2;
    static const ICON_FLAME    = 3;
    static const ICON_MAIL     = 4;
    static const ICON_THERMO   = 5;
    static const ICON_HEART    = 6;
    static const ICON_BOLT     = 7;
    static const ICON_STEPS    = 8;
    static const ICON_SUN      = 9;
    static const ICON_STAIRS   = 10;
    static const ICON_TIMER    = 11;
    static const ICON_STRESS   = 12;
    static const ICON_DROP     = 13;
    static const ICON_CLOUD    = 14;
    static const ICON_PARTLY   = 15;   // sun behind a cloud
    static const ICON_RAIN     = 16;
    static const ICON_STORM    = 17;
    static const ICON_SNOW     = 18;
    static const ICON_FOG      = 19;
    static const ICON_WIND     = 20;
    static const ICON_PHONE    = 21;
    static const ICON_BELL     = 22;
    static const ICON_MOON     = 23;
    static const ICON_GLOBE    = 24;
    static const ICON_CALENDAR = 25;

    // Draw icon `id` centred at (x, y) in the accent-free UI colour (light grey), zoomed
    // to the screen size by LayoutUtils.getIconScale(). Inputs: dc, centre, icon id.
    static function drawIcon(dc as Dc, x as Number, y as Number, id as Number) as Void {
        var k = LayoutUtils.getIconScale(dc);   // whole-number zoom keeps the lines crisp
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(k);
        switch (id) {
            case ICON_BATTERY:
                dc.drawRectangle(x - 6 * k, y - 3 * k, 11 * k, 7 * k);
                dc.fillRectangle(x + 5 * k, y - k, 2 * k, 3 * k);
                dc.fillRectangle(x - 4 * k, y - k, 7 * k, 3 * k);
                break;
            case ICON_DISTANCE:  // map pin
                dc.drawCircle(x, y - 2 * k, 3 * k);
                dc.drawLine(x - 3 * k, y - k, x, y + 5 * k);
                dc.drawLine(x + 3 * k, y - k, x, y + 5 * k);
                break;
            case ICON_FLAME:
                dc.fillCircle(x, y + 2 * k, 3 * k);
                dc.drawLine(x - 3 * k, y + k, x, y - 5 * k);
                dc.drawLine(x + 3 * k, y + k, x, y - 5 * k);
                dc.drawLine(x, y - 5 * k, x, y + 2 * k);
                break;
            case ICON_MAIL:
                dc.drawRectangle(x - 5 * k, y - 3 * k, 11 * k, 8 * k);
                dc.drawLine(x - 5 * k, y - 3 * k, x, y + k);
                dc.drawLine(x, y + k, x + 5 * k, y - 3 * k);
                break;
            case ICON_THERMO:
                dc.drawLine(x, y - 5 * k, x, y + 2 * k);
                dc.drawLine(x + k, y - 5 * k, x + k, y + 2 * k);
                dc.fillCircle(x, y + 3 * k, 2 * k);
                break;
            case ICON_HEART:
                dc.fillCircle(x - 2 * k, y - k, 2 * k);
                dc.fillCircle(x + 2 * k, y - k, 2 * k);
                dc.drawLine(x - 4 * k, y, x, y + 4 * k);
                dc.drawLine(x + 4 * k, y, x, y + 4 * k);
                dc.drawLine(x - 3 * k, y, x, y + 3 * k);
                dc.drawLine(x + 3 * k, y, x, y + 3 * k);
                dc.drawLine(x - 2 * k, y + k, x + 3 * k, y + k);
                break;
            case ICON_BOLT:
                dc.drawLine(x + 2 * k, y - 5 * k, x - 2 * k, y);
                dc.drawLine(x - 2 * k, y, x + 2 * k, y);
                dc.drawLine(x + 2 * k, y, x - 2 * k, y + 5 * k);
                break;
            case ICON_STEPS:  // two footprints
                dc.fillEllipse(x - 2 * k, y - k, 2 * k, 3 * k);
                dc.fillEllipse(x + 2 * k, y + k, 2 * k, 3 * k);
                break;
            case ICON_SUN:
                dc.drawCircle(x, y, 2 * k);
                dc.drawLine(x - 5 * k, y, x - 3 * k, y);
                dc.drawLine(x + 3 * k, y, x + 5 * k, y);
                dc.drawLine(x, y - 5 * k, x, y - 3 * k);
                dc.drawLine(x, y + 3 * k, x, y + 5 * k);
                break;
            case ICON_STAIRS:  // three steps going up to the right
                dc.drawLine(x - 5 * k, y + 4 * k, x - 2 * k, y + 4 * k);
                dc.drawLine(x - 2 * k, y + 4 * k, x - 2 * k, y + k);
                dc.drawLine(x - 2 * k, y + k, x + k, y + k);
                dc.drawLine(x + k, y + k, x + k, y - 2 * k);
                dc.drawLine(x + k, y - 2 * k, x + 4 * k, y - 2 * k);
                dc.drawLine(x + 4 * k, y - 2 * k, x + 4 * k, y - 5 * k);
                break;
            case ICON_TIMER:  // stopwatch
                dc.drawCircle(x, y + k, 4 * k);
                dc.drawLine(x, y + k, x, y - 2 * k);
                dc.drawLine(x - k, y - 5 * k, x + 2 * k, y - 5 * k);
                break;
            case ICON_STRESS:  // zigzag pulse
                dc.drawLine(x - 5 * k, y, x - 3 * k, y);
                dc.drawLine(x - 3 * k, y, x - k, y - 4 * k);
                dc.drawLine(x - k, y - 4 * k, x + k, y + 4 * k);
                dc.drawLine(x + k, y + 4 * k, x + 3 * k, y);
                dc.drawLine(x + 3 * k, y, x + 5 * k, y);
                break;
            case ICON_DROP:  // blood oxygen drop
                dc.fillCircle(x, y + 2 * k, 3 * k);
                dc.drawLine(x - 3 * k, y + k, x, y - 5 * k);
                dc.drawLine(x + 3 * k, y + k, x, y - 5 * k);
                break;
            case ICON_CLOUD:
                _cloud(dc, x, y, k);
                break;
            case ICON_PARTLY:
                dc.drawCircle(x - 2 * k, y - 3 * k, 2 * k);
                dc.drawLine(x - 6 * k, y - 3 * k, x - 5 * k, y - 3 * k);
                dc.drawLine(x - 2 * k, y - 7 * k, x - 2 * k, y - 6 * k);
                dc.drawLine(x + k, y - 6 * k, x + 2 * k, y - 7 * k);
                _cloud(dc, x + k, y + 2 * k, k);
                break;
            case ICON_RAIN:
                _cloud(dc, x, y - 2 * k, k);
                dc.drawLine(x - 3 * k, y + 3 * k, x - 4 * k, y + 5 * k);
                dc.drawLine(x, y + 3 * k, x - k, y + 5 * k);
                dc.drawLine(x + 3 * k, y + 3 * k, x + 2 * k, y + 5 * k);
                break;
            case ICON_STORM:
                _cloud(dc, x, y - 2 * k, k);
                dc.drawLine(x + k, y + 2 * k, x - k, y + 4 * k);
                dc.drawLine(x - k, y + 4 * k, x + k, y + 4 * k);
                dc.drawLine(x + k, y + 4 * k, x - k, y + 6 * k);
                break;
            case ICON_SNOW:
                _cloud(dc, x, y - 2 * k, k);
                dc.fillRectangle(x - 3 * k, y + 3 * k, k, k);
                dc.fillRectangle(x, y + 5 * k, k, k);
                dc.fillRectangle(x + 3 * k, y + 3 * k, k, k);
                break;
            case ICON_FOG:
                dc.drawLine(x - 5 * k, y - 3 * k, x + 4 * k, y - 3 * k);
                dc.drawLine(x - 4 * k, y, x + 5 * k, y);
                dc.drawLine(x - 5 * k, y + 3 * k, x + 4 * k, y + 3 * k);
                break;
            case ICON_WIND:
                dc.drawLine(x - 5 * k, y - 3 * k, x + 3 * k, y - 3 * k);
                dc.drawLine(x - 5 * k, y, x + 5 * k, y);
                dc.drawLine(x - 5 * k, y + 3 * k, x + k, y + 3 * k);
                break;
            case ICON_PHONE:
                dc.drawRectangle(x - 3 * k, y - 5 * k, 7 * k, 11 * k);
                dc.drawLine(x - k, y + 3 * k, x + 2 * k, y + 3 * k);
                break;
            case ICON_BELL:
                dc.fillCircle(x, y - k, 3 * k);
                dc.fillRectangle(x - 3 * k, y - k, 7 * k, 4 * k);
                dc.drawLine(x - 5 * k, y + 3 * k, x + 6 * k, y + 3 * k);
                dc.fillRectangle(x, y + 4 * k, k, 2 * k);
                break;
            case ICON_MOON:
                dc.fillCircle(x, y, 4 * k);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x + 2 * k, y - 2 * k, 4 * k);
                dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
                break;
            case ICON_GLOBE:
                dc.drawCircle(x, y, 4 * k);
                dc.drawLine(x - 4 * k, y, x + 5 * k, y);
                dc.drawEllipse(x, y, 2 * k, 4 * k);
                break;
            case ICON_CALENDAR:
                dc.drawRectangle(x - 5 * k, y - 4 * k, 11 * k, 9 * k);
                dc.drawLine(x - 5 * k, y - 2 * k, x + 5 * k, y - 2 * k);
                dc.fillRectangle(x - 3 * k, y - 6 * k, k, 3 * k);
                dc.fillRectangle(x + 3 * k, y - 6 * k, k, 3 * k);
                break;
        }
    }

    // Small filled cloud centred at (x, y), about 10x6 px times the icon zoom `k`.
    private static function _cloud(dc as Dc, x as Number, y as Number, k as Number) as Void {
        dc.fillCircle(x - 2 * k, y, 2 * k);
        dc.fillCircle(x + k, y - k, 3 * k);
        dc.fillCircle(x + 4 * k, y + k, 2 * k);
        dc.fillRectangle(x - 4 * k, y + k, 9 * k, 2 * k);
    }
}
