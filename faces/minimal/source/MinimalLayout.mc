// Purpose: Layout grid and colours of the Minimal face ("Heart focus"), shared by its
// renderers and tests.
// CLAUDE.md ref: Section 4.2b — offsets in 208 px design units, scaled with LayoutUtils.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class MinimalLayout {

    // Rows: centre of each element, from the screen centre (208 px design units).
    // Glance order: the time, then field 1 (heart rate) with its zone bar, then fields 2
    // and 3, then the extras (weather, field 4).
    public static const ROW_WEATHER = -84;
    public static const ROW_DATE    = -64;
    public static const ROW_TIME    = -22;
    public static const ROW_HERO    = 26;
    public static const ROW_ZONES   = 44;
    public static const ROW_STATS   = 63;
    public static const ROW_FIELD4  = 85;

    // Seconds: small grey digits right of the date (the date then uses short day names),
    // or under the date in the sub-display of Instinct-style watches.
    public static const SECONDS_X = 48;   // from the screen centre

    // Icon + text items (weather, fields 2 and 3, field 4): icon box width and gap.
    public static const ICON_W   = 10;
    public static const ICON_GAP = 3;
    public static const ITEM_HALF_W = 44;   // widest half of the weather and field 4 items

    // Field 1 (the hero): its value in the big hero font, icon on the left, and the room
    // it may use (also the live heart rate clip, with the zone bar).
    public static const HERO_HALF_W = 56;
    public static const HERO_GAP    = 4;

    // Heart rate zone bar under the hero: five segments, the current zone taller.
    public static const ZONE_W        = 15;
    public static const ZONE_GAP      = 2;
    public static const ZONE_H        = 4;
    public static const ZONE_H_ACTIVE = 8;

    // Fields 2 and 3: icon + value centred on -STATS_X and +STATS_X, each in its own cell.
    public static const STATS_X     = 31;
    public static const STAT_HALF_W = 29;

    // Watches with a sub-display (Instinct): the date moves into it and the rest of the
    // stack moves down just enough for the time to clear it, plus this gap.
    public static const SUBSCREEN_GAP = 2;
    // The rows under the time follow it down, less this much of the gap between the time
    // and field 1 (so small Instinct screens keep field 4 on the screen).
    public static const STATS_SLACK = 11;

    // Tick ring: 12 ticks inside the screen edge, at least 2 px wide (readable in motion).
    public static const TICK_MARGIN  = 3;
    public static const TICK_HOUR    = 4;
    public static const TICK_QUARTER = 7;
    public static const TICK_PEN     = 2;

    // Colours: only channels 00/55/AA/FF, so 64-colour MIP screens show them as designed.
    public static const COLOR_TICK  = 0x555555;  // hour ticks (12 o'clock is the accent)
    public static const COLOR_TRACK = 0x555555;  // zone bar segments not in use
    public static const COLOR_ZONE1 = 0xAAAAAA;  // Garmin zone colours: grey, blue, green,
    public static const COLOR_ZONE2 = 0x00AAFF;  // orange, red
    public static const COLOR_ZONE3 = 0x00FF55;
    public static const COLOR_ZONE4 = 0xFFAA00;
    public static const COLOR_ZONE5 = 0xFF0000;

    // Heart rate zone 1..5 of a heart rate, or 0 below zone 1 or when unknown.
    // Inputs: heart rate (bpm, -1 if none), zones as the snapshot holds
    // them (zone 1 minimum, then the maximum of zones 1..5) or null. Output: 0..5.
    static function getHeartRateZone(hr as Number, zones as Array<Number>?) as Number {
        if (zones == null || hr <= 0) { return 0; }
        var z = zones as Array<Number>;
        if (z.size() < 6 || hr < z[0]) { return 0; }
        for (var i = 1; i < 5; i++) {
            if (hr <= z[i]) { return i; }
        }
        return 5;
    }

    // Colour of heart rate zone 1..5, white for 0 (below zone 1 or unknown).
    // Input: zone 0..5. Output: colour.
    static function getZoneColor(zone as Number) as Number {
        switch (zone) {
            case 1: return COLOR_ZONE1;
            case 2: return COLOR_ZONE2;
            case 3: return COLOR_ZONE3;
            case 4: return COLOR_ZONE4;
            case 5: return COLOR_ZONE5;
        }
        return Graphics.COLOR_WHITE;
    }

    // Vertical offset of the time and the rows under it on this screen (screen pixels):
    // on sub-display watches, how far the time must move down to clear the sub-display;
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

    // Screen y of a design row, with the sub-display shift (the time's own shift, or the
    // smaller shift of the rows under it). Inputs: dc, design row, sub-display box or
    // null. Output: pixels.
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

    // Region [x, y, w, h] of field 1: its value and the zone bar under it. Also the live
    // heart rate clip of field 1. Inputs: dc, sub-display box or null. Output: rectangle.
    static function getHeroClip(dc as Dc, subscreen as [Number, Number, Number, Number]?)
        as [Number, Number, Number, Number] {
        var halfW  = LayoutUtils.scale(dc, HERO_HALF_W);
        var top    = rowY(dc, ROW_HERO, subscreen) - dc.getFontHeight(FontUtils.getLabel()) / 2;
        var bottom = rowY(dc, ROW_ZONES, subscreen) + getZoneHeight(dc, true) / 2 + 1;
        return [dc.getWidth() / 2 - halfW, top, 2 * halfW, bottom - top];
    }

    // Height of a zone bar segment in pixels (the current zone is taller).
    // Inputs: dc, whether it is the current zone. Output: pixels, at least 2.
    static function getZoneHeight(dc as Dc, active as Boolean) as Number {
        var h = LayoutUtils.scale(dc, active ? ZONE_H_ACTIVE : ZONE_H);
        return (h < 2) ? 2 : h;
    }

    // Region [x, y, w, h] of field 2 (cell 0, left) or field 3 (cell 1, right). Also the
    // live heart rate clip of that field. Inputs: dc, sub-display box or null, cell.
    // Output: the rectangle.
    static function getStatClip(
        dc as Dc, subscreen as [Number, Number, Number, Number]?, cell as Number
    ) as [Number, Number, Number, Number] {
        var halfW = LayoutUtils.scale(dc, STAT_HALF_W);
        var x     = dc.getWidth() / 2 + LayoutUtils.scale(dc, (cell == 0) ? -STATS_X : STATS_X);
        var h     = dc.getFontHeight(FontUtils.getSmall());
        return [x - halfW, rowY(dc, ROW_STATS, subscreen) - h / 2, 2 * halfW, h];
    }

    // Centre [x, y] of the weather item: above the date, or left of the sub-display on
    // Instinct-style watches (upper of two lines, field 4 under it).
    // Inputs: dc, sub-display box or null. Output: the point.
    static function getWeatherCenter(
        dc as Dc, subscreen as [Number, Number, Number, Number]?
    ) as [Number, Number] {
        if (subscreen != null) {
            return _besideSubscreen(dc, subscreen as [Number, Number, Number, Number], -1);
        }
        return [dc.getWidth() / 2, dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_WEATHER)];
    }

    // Centre [x, y] of field 4: at the bottom, or left of the sub-display under the
    // weather on Instinct-style watches (their short screens have no room at the bottom).
    // Inputs: dc, sub-display box or null. Output: the point.
    static function getField4Center(
        dc as Dc, subscreen as [Number, Number, Number, Number]?
    ) as [Number, Number] {
        if (subscreen != null) {
            return _besideSubscreen(dc, subscreen as [Number, Number, Number, Number], 1);
        }
        return [dc.getWidth() / 2, rowY(dc, ROW_FIELD4, null)];
    }

    // Line -1 (upper) or 1 (lower) of the two items left of the sub-display.
    private static function _besideSubscreen(
        dc as Dc, sub as [Number, Number, Number, Number], line as Number
    ) as [Number, Number] {
        var half = dc.getFontHeight(FontUtils.getSmall()) / 2 + 1;
        return [sub[0] - LayoutUtils.scale(dc, SUBSCREEN_GAP) - LayoutUtils.scale(dc, ITEM_HALF_W),
            sub[1] + sub[3] / 2 + line * half];
    }

    // Widest an icon + text item centred on the screen at row y may be (weather, field 4):
    // at most 2 * ITEM_HALF_W, and inside the screen edge.
    // Inputs: dc, centre y of the item. Output: pixels.
    static function getItemMaxWidth(dc as Dc, y as Number) as Number {
        var byTicks = 2 * getClearHalfWidth(dc, y, FontUtils.getSmall());
        var byDesign = 2 * LayoutUtils.scale(dc, ITEM_HALF_W);
        return (byTicks < byDesign) ? byTicks : byDesign;
    }

    // Half-width from the screen centre that a line of text centred on row y may reach
    // inside the screen edge (at its corner farthest from the centre). The 12 ticks are
    // sparse, so the layout keeps texts off them (tests/test_minimal_layout.py).
    // Inputs: dc, centre y of the line, its font. Output: pixels (0 if none).
    static function getClearHalfWidth(dc as Dc, y as Number, font as Graphics.FontType)
        as Number {
        var r  = LayoutUtils.getScreenSize(dc) / 2 - LayoutUtils.scale(dc, TICK_MARGIN) - 2;
        var dy = y - dc.getHeight() / 2;
        dy = ((dy < 0) ? -dy : dy) + dc.getFontHeight(font) / 2;
        var room = r * r - dy * dy;
        return (room > 0) ? Math.sqrt(room).toNumber() : 0;
    }

    // Screen x of the centre of the seconds digits. Inputs: dc, sub-display box or null.
    static function getSecondsX(dc as Dc, subscreen as [Number, Number, Number, Number]?)
        as Number {
        if (subscreen == null) {
            return dc.getWidth() / 2 + LayoutUtils.scale(dc, SECONDS_X);
        }
        var sub = subscreen as [Number, Number, Number, Number];
        return sub[0] + sub[2] / 2;
    }

    // Screen y of the centre of the seconds digits: on the date row, or in the sub-display
    // under the day and date lines (getSubDateLineY). Inputs: dc, sub-display box or null.
    static function getSecondsY(dc as Dc, subscreen as [Number, Number, Number, Number]?)
        as Number {
        if (subscreen == null) {
            return dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_DATE);
        }
        return getSubDateLineY(dc, subscreen as [Number, Number, Number, Number], 2);
    }

    // Centre y of the day (line 0), date (line 1) or seconds (line 2) in the sub-display.
    // Inputs: dc, sub-display box, line. Output: pixels.
    static function getSubDateLineY(
        dc as Dc, sub as [Number, Number, Number, Number], line as Number
    ) as Number {
        var step = dc.getFontHeight(FontUtils.getSmall()) + 1;
        return sub[1] + sub[3] / 2 + (line - 1) * step;
    }

    // Clip rectangle [x, y, w, h] around the seconds digits, sized from the real font.
    // Inputs: dc, sub-display box or null. Output: the rectangle (allocate once).
    static function getSecondsClip(
        dc as Dc, subscreen as [Number, Number, Number, Number]?
    ) as [Number, Number, Number, Number] {
        var font = FontUtils.getSmall();
        var w    = dc.getTextWidthInPixels("88", font) + 2;
        var h    = dc.getFontHeight(font);
        var y    = getSecondsY(dc, subscreen);
        return [getSecondsX(dc, subscreen) - w / 2, y - h / 2, w, h];
    }
}
