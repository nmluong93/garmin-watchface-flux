// Purpose: Layout grid and colours of the Minimal face, shared by its renderers and tests.
// CLAUDE.md ref: Section 4.2b — offsets in 208 px design units, scaled with LayoutUtils.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class MinimalLayout {

    // Rows: centre of each element, from the screen centre (208 px design units).
    public static const ROW_WEATHER = -74;
    public static const ROW_DATE    = -50;
    public static const ROW_TIME    = -14;
    public static const ROW_PILL    = 36;
    public static const ROW_LABEL   = 62;
    public static const ROW_FIELD4  = 78;

    // Seconds: small grey digits (caption font) centred under the time, or under the date
    // in the sub-display of Instinct-style watches.
    public static const SECONDS_DY = 29;   // from the time's centre

    // Icon + text items (weather, field 4): icon box width and gap to the text.
    public static const ICON_W   = 10;
    public static const ICON_GAP = 3;
    public static const ITEM_HALF_W = 40;   // widest half of an item, clear of the ticks

    // Watches with a sub-display (Instinct): the date moves into it and the rest of the
    // stack moves down just enough for the time to clear it, plus this gap.
    public static const SUBSCREEN_GAP = 2;
    // The pill and captions follow the time down, less this much of the gap between the
    // time and the pill (so small Instinct screens keep the captions inside the ticks).
    public static const STATS_SLACK = 11;

    // Stats pill: outline box and the three cells (HR | steps | battery).
    public static const PILL_HALF_W   = 72;
    public static const PILL_HALF_H   = 13;
    public static const PILL_PEN      = 2;
    public static const CELL_X        = 48;   // centre of the side cells
    public static const DIVIDER_X     = 24;   // dividers between the cells
    public static const DIVIDER_HALF  = 7;

    // Tick ring: 60 ticks inside the screen edge.
    public static const TICK_MARGIN   = 3;
    public static const TICK_MINOR    = 4;
    public static const TICK_HOUR     = 8;
    public static const TICK_QUARTER  = 12;

    // Colours. The accent (date, right-hand ticks) is the accent colour setting.
    public static const COLOR_TICK       = 0xAAAAAA;  // left-hand hour ticks
    public static const COLOR_TICK_DIM   = 0x555555;  // left-hand minute ticks
    public static const COLOR_OUTLINE    = 0xAAAAAA;  // pill outline and dividers
    public static const COLOR_LABEL      = 0xAAAAAA;  // HR · STEPS · BATT

    // Vertical offset of the time, pill and labels on this screen (screen pixels): on
    // sub-display watches, how far the time must move down to clear the sub-display;
    // else 0. Uses the loaded time font. Inputs: dc, sub-display box or null. Output: px.
    static function getShift(dc as Dc, subscreen as [Number, Number, Number, Number]?)
        as Number {
        if (subscreen == null) { return 0; }
        var sub     = subscreen as [Number, Number, Number, Number];
        var timeTop = dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_TIME)
            - dc.getFontHeight(FontUtils.getTime()) / 2;
        var need = sub[1] + sub[3] + LayoutUtils.scale(dc, SUBSCREEN_GAP) - timeTop;
        return (need > 0) ? need : 0;
    }

    // Screen y of a design row, with the sub-display shift (the time's own shift, or
    // the smaller stats shift for the pill and captions). Inputs: dc, design row,
    // sub-display box or null. Output: pixels.
    static function rowY(
        dc as Dc, row as Number, subscreen as [Number, Number, Number, Number]?
    ) as Number {
        var shift = getShift(dc, subscreen);
        if (row != ROW_TIME) {
            shift -= LayoutUtils.scale(dc, STATS_SLACK);
            shift = (shift > 0) ? shift : 0;
        }
        return dc.getHeight() / 2 + LayoutUtils.scale(dc, row) + shift;
    }

    // Clip rectangle [x, y, w, h] inside pill cell 0 (left), 1 (middle) or 2 (right),
    // clear of the outline and dividers: the room a value may use, and the region of the
    // live heart rate partial update. The side cells stop where the rounded end starts.
    // Inputs: dc, sub-display box or null, cell index. Output: the rectangle.
    static function getCellClip(
        dc as Dc, subscreen as [Number, Number, Number, Number]?, cell as Number
    ) as [Number, Number, Number, Number] {
        var cx    = dc.getWidth() / 2;
        var pen   = LayoutUtils.scale(dc, PILL_PEN);
        var pen1  = (pen < 1) ? 1 : pen;
        var div   = LayoutUtils.scale(dc, DIVIDER_X);
        var end   = LayoutUtils.scale(dc, PILL_HALF_W) - LayoutUtils.scale(dc, PILL_HALF_H) / 2;
        var halfH = LayoutUtils.scale(dc, PILL_HALF_H) - pen1 - 1;
        var y     = rowY(dc, ROW_PILL, subscreen);
        var left;
        var right;
        if (cell == 0) {
            left  = cx - end;
            right = cx - div - pen1 - 1;
        } else if (cell == 1) {
            left  = cx - div + pen1 + 1;
            right = cx + div - pen1 - 1;
        } else {
            left  = cx + div + pen1 + 1;
            right = cx + end;
        }
        return [left, y - halfH, right - left, 2 * halfH];
    }

    // Centre [x, y] of the weather item: above the date, or just left of the sub-display
    // on Instinct-style watches. Inputs: dc, sub-display box or null. Output: the point.
    static function getWeatherCenter(
        dc as Dc, subscreen as [Number, Number, Number, Number]?
    ) as [Number, Number] {
        if (subscreen != null) {
            var sub = subscreen as [Number, Number, Number, Number];
            return [sub[0] - LayoutUtils.scale(dc, SUBSCREEN_GAP)
                - LayoutUtils.scale(dc, ITEM_HALF_W), sub[1] + sub[3] / 2];
        }
        return [dc.getWidth() / 2, dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_WEATHER)];
    }

    // Widest the caption of a cell may be: clear of the dots between captions and, for the
    // side cells, of the minute ticks at the caption's lower outer corner.
    // Inputs: dc, sub-display box or null, cell 0..2. Output: pixels.
    static function getCaptionMaxWidth(
        dc as Dc, subscreen as [Number, Number, Number, Number]?, cell as Number
    ) as Number {
        var byDots = 2 * LayoutUtils.scale(dc, CELL_X - DIVIDER_X - ICON_GAP);
        if (cell == 1) { return byDots; }
        var y = rowY(dc, ROW_LABEL, subscreen);
        var byTicks = 2 * (getClearHalfWidth(dc, y, FontUtils.getLabel())
            - LayoutUtils.scale(dc, CELL_X));
        return (byTicks < byDots) ? byTicks : byDots;
    }

    // Widest an icon + text item centred on the screen at row y may be (weather, field 4):
    // at most 2 * ITEM_HALF_W, and clear of the minute ticks.
    // Inputs: dc, centre y of the item. Output: pixels.
    static function getItemMaxWidth(dc as Dc, y as Number) as Number {
        var byTicks = 2 * getClearHalfWidth(dc, y, FontUtils.getSmall());
        var byDesign = 2 * LayoutUtils.scale(dc, ITEM_HALF_W);
        return (byTicks < byDesign) ? byTicks : byDesign;
    }

    // Half-width from the screen centre that a line of text centred on row y may reach
    // without touching the minute ticks (at its corner farthest from the centre).
    // Inputs: dc, centre y of the line, its font. Output: pixels (0 if none).
    static function getClearHalfWidth(dc as Dc, y as Number, font as Graphics.FontType)
        as Number {
        var r  = LayoutUtils.getScreenSize(dc) / 2 - LayoutUtils.scale(dc, TICK_MARGIN)
            - LayoutUtils.scale(dc, TICK_MINOR) - 2;
        var dy = y - dc.getHeight() / 2;
        dy = ((dy < 0) ? -dy : dy) + dc.getFontHeight(font) / 2;
        var room = r * r - dy * dy;
        return (room > 0) ? Math.sqrt(room).toNumber() : 0;
    }

    // Screen x of the centre of the seconds digits. Inputs: dc, sub-display box or null.
    static function getSecondsX(dc as Dc, subscreen as [Number, Number, Number, Number]?)
        as Number {
        if (subscreen == null) { return dc.getWidth() / 2; }
        var sub = subscreen as [Number, Number, Number, Number];
        return sub[0] + sub[2] / 2;
    }

    // Screen y of the centre of the seconds digits: under the time, or in the sub-display
    // under the day and date lines (getSubDateLineY). Inputs: dc, sub-display box or null.
    static function getSecondsY(dc as Dc, subscreen as [Number, Number, Number, Number]?)
        as Number {
        if (subscreen == null) {
            return rowY(dc, ROW_TIME, null) + LayoutUtils.scale(dc, SECONDS_DY);
        }
        return getSubDateLineY(dc, subscreen as [Number, Number, Number, Number], 1)
            + dc.getFontHeight(FontUtils.getSmall()) / 2
            + dc.getFontHeight(FontUtils.getLabel()) / 2 + 1;
    }

    // Centre y of the day (line 0) or date (line 1) in the sub-display.
    // Inputs: dc, sub-display box, line. Output: pixels.
    static function getSubDateLineY(
        dc as Dc, sub as [Number, Number, Number, Number], line as Number
    ) as Number {
        var half = dc.getFontHeight(FontUtils.getSmall()) / 2 + 1;
        return sub[1] + sub[3] / 2 + ((line == 0) ? -half : half);
    }

    // Clip rectangle [x, y, w, h] around the seconds digits, sized from the real font.
    // Inputs: dc, sub-display box or null. Output: the rectangle (allocate once).
    static function getSecondsClip(
        dc as Dc, subscreen as [Number, Number, Number, Number]?
    ) as [Number, Number, Number, Number] {
        var font = FontUtils.getLabel();
        var w    = dc.getTextWidthInPixels("88", font) + 2;
        var h    = dc.getFontHeight(font);
        var y    = getSecondsY(dc, subscreen);
        return [getSecondsX(dc, subscreen) - w / 2, y - h / 2, w, h];
    }
}
