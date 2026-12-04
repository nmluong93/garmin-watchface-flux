// Purpose: Reusable drawing primitives shared across components.
// CLAUDE.md ref: Section 2.1 — Stateless utility. No data reads, no state.

import Toybox.Graphics;
import Toybox.Lang;

class DrawUtils {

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
    // Tiny line-art icons (about 10x10 px), drawn with primitives only.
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

    // Draw icon `id` centred at (x, y) in the accent-free UI colour (light grey).
    static function drawIcon(dc as Dc, x as Number, y as Number, id as Number) as Void {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        switch (id) {
            case ICON_BATTERY:
                dc.drawRectangle(x - 6, y - 3, 11, 7);
                dc.fillRectangle(x + 5, y - 1, 2, 3);
                dc.fillRectangle(x - 4, y - 1, 7, 3);
                break;
            case ICON_DISTANCE:  // map pin
                dc.drawCircle(x, y - 2, 3);
                dc.drawLine(x - 3, y - 1, x, y + 5);
                dc.drawLine(x + 3, y - 1, x, y + 5);
                break;
            case ICON_FLAME:
                dc.fillCircle(x, y + 2, 3);
                dc.drawLine(x - 3, y + 1, x, y - 5);
                dc.drawLine(x + 3, y + 1, x, y - 5);
                dc.drawLine(x, y - 5, x, y + 2);
                break;
            case ICON_MAIL:
                dc.drawRectangle(x - 5, y - 3, 11, 8);
                dc.drawLine(x - 5, y - 3, x, y + 1);
                dc.drawLine(x, y + 1, x + 5, y - 3);
                break;
            case ICON_THERMO:
                dc.drawLine(x, y - 5, x, y + 2);
                dc.drawLine(x + 1, y - 5, x + 1, y + 2);
                dc.fillCircle(x, y + 3, 2);
                break;
            case ICON_HEART:
                dc.fillCircle(x - 2, y - 1, 2);
                dc.fillCircle(x + 2, y - 1, 2);
                dc.drawLine(x - 4, y, x, y + 4);
                dc.drawLine(x + 4, y, x, y + 4);
                dc.drawLine(x - 3, y, x, y + 3);
                dc.drawLine(x + 3, y, x, y + 3);
                dc.drawLine(x - 2, y + 1, x + 3, y + 1);
                break;
            case ICON_BOLT:
                dc.drawLine(x + 2, y - 5, x - 2, y);
                dc.drawLine(x - 2, y, x + 2, y);
                dc.drawLine(x + 2, y, x - 2, y + 5);
                break;
            case ICON_STEPS:  // two footprints
                dc.fillEllipse(x - 2, y - 1, 2, 3);
                dc.fillEllipse(x + 2, y + 1, 2, 3);
                break;
            case ICON_SUN:
                dc.drawCircle(x, y, 2);
                dc.drawLine(x - 5, y, x - 3, y);
                dc.drawLine(x + 3, y, x + 5, y);
                dc.drawLine(x, y - 5, x, y - 3);
                dc.drawLine(x, y + 3, x, y + 5);
                break;
            case ICON_STAIRS:  // three steps going up to the right
                dc.drawLine(x - 5, y + 4, x - 2, y + 4);
                dc.drawLine(x - 2, y + 4, x - 2, y + 1);
                dc.drawLine(x - 2, y + 1, x + 1, y + 1);
                dc.drawLine(x + 1, y + 1, x + 1, y - 2);
                dc.drawLine(x + 1, y - 2, x + 4, y - 2);
                dc.drawLine(x + 4, y - 2, x + 4, y - 5);
                break;
            case ICON_TIMER:  // stopwatch
                dc.drawCircle(x, y + 1, 4);
                dc.drawLine(x, y + 1, x, y - 2);
                dc.drawLine(x - 1, y - 5, x + 2, y - 5);
                break;
            case ICON_STRESS:  // zigzag pulse
                dc.drawLine(x - 5, y, x - 3, y);
                dc.drawLine(x - 3, y, x - 1, y - 4);
                dc.drawLine(x - 1, y - 4, x + 1, y + 4);
                dc.drawLine(x + 1, y + 4, x + 3, y);
                dc.drawLine(x + 3, y, x + 5, y);
                break;
            case ICON_DROP:  // blood oxygen drop
                dc.fillCircle(x, y + 2, 3);
                dc.drawLine(x - 3, y + 1, x, y - 5);
                dc.drawLine(x + 3, y + 1, x, y - 5);
                break;
            case ICON_CLOUD:
                _cloud(dc, x, y);
                break;
            case ICON_PARTLY:
                dc.drawCircle(x - 2, y - 3, 2);
                dc.drawLine(x - 6, y - 3, x - 5, y - 3);
                dc.drawLine(x - 2, y - 7, x - 2, y - 6);
                dc.drawLine(x + 1, y - 6, x + 2, y - 7);
                _cloud(dc, x + 1, y + 2);
                break;
            case ICON_RAIN:
                _cloud(dc, x, y - 2);
                dc.drawLine(x - 3, y + 3, x - 4, y + 5);
                dc.drawLine(x, y + 3, x - 1, y + 5);
                dc.drawLine(x + 3, y + 3, x + 2, y + 5);
                break;
            case ICON_STORM:
                _cloud(dc, x, y - 2);
                dc.drawLine(x + 1, y + 2, x - 1, y + 4);
                dc.drawLine(x - 1, y + 4, x + 1, y + 4);
                dc.drawLine(x + 1, y + 4, x - 1, y + 6);
                break;
            case ICON_SNOW:
                _cloud(dc, x, y - 2);
                dc.fillRectangle(x - 3, y + 3, 1, 1);
                dc.fillRectangle(x, y + 5, 1, 1);
                dc.fillRectangle(x + 3, y + 3, 1, 1);
                break;
            case ICON_FOG:
                dc.drawLine(x - 5, y - 3, x + 4, y - 3);
                dc.drawLine(x - 4, y, x + 5, y);
                dc.drawLine(x - 5, y + 3, x + 4, y + 3);
                break;
            case ICON_WIND:
                dc.drawLine(x - 5, y - 3, x + 3, y - 3);
                dc.drawLine(x - 5, y, x + 5, y);
                dc.drawLine(x - 5, y + 3, x + 1, y + 3);
                break;
            case ICON_PHONE:
                dc.drawRectangle(x - 3, y - 5, 7, 11);
                dc.drawLine(x - 1, y + 3, x + 2, y + 3);
                break;
            case ICON_BELL:
                dc.fillCircle(x, y - 1, 3);
                dc.fillRectangle(x - 3, y - 1, 7, 4);
                dc.drawLine(x - 5, y + 3, x + 6, y + 3);
                dc.fillRectangle(x, y + 4, 1, 2);
                break;
            case ICON_MOON:
                dc.fillCircle(x, y, 4);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x + 2, y - 2, 4);
                dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
                break;
            case ICON_GLOBE:
                dc.drawCircle(x, y, 4);
                dc.drawLine(x - 4, y, x + 5, y);
                dc.drawEllipse(x, y, 2, 4);
                break;
            case ICON_CALENDAR:
                dc.drawRectangle(x - 5, y - 4, 11, 9);
                dc.drawLine(x - 5, y - 2, x + 5, y - 2);
                dc.fillRectangle(x - 3, y - 6, 1, 3);
                dc.fillRectangle(x + 3, y - 6, 1, 3);
                break;
        }
    }

    // Small filled cloud centred at (x, y), about 10x6 px.
    private static function _cloud(dc as Dc, x as Number, y as Number) as Void {
        dc.fillCircle(x - 2, y, 2);
        dc.fillCircle(x + 1, y - 1, 3);
        dc.fillCircle(x + 4, y + 1, 2);
        dc.fillRectangle(x - 4, y + 1, 9, 2);
    }
}
