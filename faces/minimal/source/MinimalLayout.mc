// Purpose: Layout grid and colours of the Minimal face, shared by its renderers and tests.
// CLAUDE.md ref: Section 4.2b — offsets in 208 px design units, scaled with LayoutUtils.

import Toybox.Graphics;
import Toybox.Lang;

class MinimalLayout {

    // Rows: centre of each element, from the screen centre (208 px design units).
    public static const ROW_DATE  = -50;
    public static const ROW_TIME  = -14;
    public static const ROW_PILL  = 36;
    public static const ROW_LABEL = 64;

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

    // Colours (from the design; watches with fewer colours map to the nearest one).
    public static const COLOR_ACCENT     = 0x55FF00;  // date, right ticks (green on 8-colour MIP)
    public static const COLOR_ACCENT_DIM = 0x55AA00;  // right-hand minute ticks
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

    // Clip rectangle [x, y, w, h] inside the heart rate cell of the pill, clear of the
    // outline and divider, for the live heart rate partial update.
    // Inputs: dc, sub-display box or null. Output: the rectangle (allocate once).
    static function getHeartRateClip(
        dc as Dc, subscreen as [Number, Number, Number, Number]?
    ) as [Number, Number, Number, Number] {
        var cx    = dc.getWidth() / 2;
        var pen   = LayoutUtils.scale(dc, PILL_PEN);
        var pen1  = (pen < 1) ? 1 : pen;
        var left  = cx - LayoutUtils.scale(dc, PILL_HALF_W) + LayoutUtils.scale(dc, PILL_HALF_H);
        var right = cx - LayoutUtils.scale(dc, DIVIDER_X) - pen1 - 1;
        var halfH = LayoutUtils.scale(dc, PILL_HALF_H) - pen1 - 1;
        var y     = rowY(dc, ROW_PILL, subscreen);
        return [left, y - halfH, right - left, 2 * halfH];
    }
}
