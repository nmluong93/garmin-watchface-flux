// Purpose: Layout grid, colours and gauge maths of the Minimal face ("Zone arcs"), shared
// by its renderers and tests.
// CLAUDE.md ref: Section 4.2b — offsets in 208 px design units, scaled with LayoutUtils.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class MinimalLayout {

    // Rows: centre of each element, from the screen centre (208 px design units).
    // Glance order: the time, then fields 1 and 2 beside their edge gauges, then field 3,
    // then the extras (weather, field 4).
    public static const ROW_WEATHER = -84;
    public static const ROW_DATE    = -64;
    public static const ROW_TIME    = -20;
    public static const ROW_SIDE_ICON  = 23;
    public static const ROW_SIDE_VALUE = 42;
    public static const ROW_STAT    = 63;
    public static const ROW_FIELD4  = 83;

    // Seconds: small grey digits right of the short date, or under the date in the
    // sub-display of Instinct-style watches.
    public static const SECONDS_X = 40;   // from the screen centre

    // Icon + text items (field 3, weather, field 4): icon box width and gap.
    public static const ICON_W   = 10;
    public static const ICON_GAP = 3;
    public static const ITEM_HALF_W = 44;   // widest half of the weather and field 4 items
    public static const STAT_HALF_W = 28;   // widest half of field 3 (clear of the values)
    public static const FIELD4_HALF_W = 29; // widest half of field 4 (between the gauge ends)

    // Fields 1 (left) and 2 (right): icon over a big value, centred on -SIDE_X / +SIDE_X.
    // SIDE_HALF_W is the room a value may use (also its live heart rate clip).
    public static const SIDE_X      = 43;
    public static const SIDE_HALF_W = 26;

    // Edge gauges: arcs inside the screen edge in the lower corners, in clock degrees
    // (0 = 12 o'clock, clockwise). Left: field 1 (heart rate zones, bottom up), right:
    // field 2 (progress from the 3 o'clock end down).
    public static const ARC_MARGIN     = 7;    // from the screen edge to the arc centre line
    public static const ARC_PEN        = 5;
    public static const LEFT_ARC_FROM  = 200;
    public static const LEFT_ARC_TO    = 260;
    public static const RIGHT_ARC_FROM = 100;
    public static const RIGHT_ARC_TO   = 160;
    public static const ZONE_GAP_DEG   = 1;    // gap at each end of a heart rate zone segment
    public static const MARKER_R       = 5;    // current heart rate dot on the zone arc
    public static const MARKER_INNER   = 3;
    public static const MARKER_INSET_DEG = 3;  // keeps the dot inside the arc ends

    // Watches with a sub-display (Instinct): the date moves into it and the rest of the
    // stack moves down just enough for the time to clear it, plus this gap.
    public static const SUBSCREEN_GAP = 2;
    // The rows under the time follow it down, less this much of the gap between the time
    // and the side fields (so small Instinct screens keep field 3 on the screen).
    public static const STATS_SLACK = 14;

    // Colours: only channels 00/55/AA/FF, so 64-colour MIP screens show them as designed.
    public static const COLOR_TRACK = 0x555555;  // gauge track and unused zones
    public static const COLOR_DIM   = 0xAAAAAA;  // field 3 and field 4 text
    public static const COLOR_ZONE1 = 0xAAAAAA;  // Garmin zone colours: grey, blue, green,
    public static const COLOR_ZONE2 = 0x00AAFF;  // orange, red
    public static const COLOR_ZONE3 = 0x00FF55;
    public static const COLOR_ZONE4 = 0xFFAA00;
    public static const COLOR_ZONE5 = 0xFF0000;

    // Heart rate zone 1..5 of a heart rate, or 0 below zone 1 or when unknown.
    // Inputs: heart rate (bpm, -1 if none), zones as the snapshot holds them (zone 1
    // minimum, then the maximum of zones 1..5) or null. Output: 0..5.
    static function getHeartRateZone(hr as Number, zones as Array<Number>?) as Number {
        if (zones == null || hr <= 0) { return 0; }
        var z = zones as Array<Number>;
        if (z.size() < 6 || hr < z[0]) { return 0; }
        for (var i = 1; i < 5; i++) {
            if (hr <= z[i]) { return i; }
        }
        return 5;
    }

    // Where the heart rate sits along the five zone segments, 0..100 (0 below zone 1):
    // zone z covers 20 points, the heart rate in proportion inside it.
    // Inputs: as getHeartRateZone. Output: percent along the arc.
    static function getHeartRatePosition(hr as Number, zones as Array<Number>?) as Number {
        var zone = getHeartRateZone(hr, zones);
        if (zone == 0) { return 0; }
        var z    = zones as Array<Number>;
        var lo   = z[zone - 1];
        var span = z[zone] - lo;
        var part = (span > 0) ? MathUtils.clamp((hr - lo) * 20 / span, 0, 20) : 20;
        return (zone - 1) * 20 + part;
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

    // Progress 0..100 of a field that has a natural goal or range (steps toward the goal,
    // battery, Body Battery, stress, weekly active minutes, move bar), or -1 for a field
    // without one (its gauge then shows only the track).
    // Inputs: field id, snapshot. Output: percent or -1.
    static function getFieldProgress(field as Number, snapshot as SensorSnapshot) as Number {
        switch (field) {
            case FIELD_STEPS:
            case FIELD_STEPS_GOAL:
                return _percent(snapshot.steps, snapshot.stepsGoal);
            case FIELD_BATTERY:
                return _level(snapshot.batteryPercent);
            case FIELD_BODY_BATTERY:
                return _level(snapshot.bodyBattery);
            case FIELD_STRESS:
                return _level(snapshot.stress);
            case FIELD_ACTIVE_GOAL:
                return _percent(snapshot.activeMinutes, snapshot.activeMinutesWeekGoal);
            case FIELD_MOVE_BAR:
                return (snapshot.moveBarLevel < 0) ? -1 : _level(snapshot.moveBarLevel * 20);
        }
        return -1;
    }

    // value / goal as 0..100, or -1 without a goal.
    private static function _percent(value as Number, goal as Number) as Number {
        if (goal <= 0) { return -1; }
        return MathUtils.clamp(value * 100 / goal, 0, 100);
    }

    // A 0..100 level, or -1 when the sensor has none (negative).
    private static function _level(value as Number) as Number {
        return (value < 0) ? -1 : MathUtils.clamp(value, 0, 100);
    }

    // Radius in pixels of the centre line of the edge gauges. Input: dc. Output: pixels.
    static function getArcRadius(dc as Dc) as Number {
        return LayoutUtils.getScreenSize(dc) / 2 - LayoutUtils.scale(dc, ARC_MARGIN);
    }

    // Pen width in pixels of the edge gauges, at least 3 (readable in motion).
    // Input: dc. Output: pixels.
    static function getArcPen(dc as Dc) as Number {
        var pen = LayoutUtils.scale(dc, ARC_PEN);
        return (pen < 3) ? 3 : pen;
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

    // Screen x of side field 0 (field 1, left) or 1 (field 2, right). Inputs: dc, side.
    static function getSideX(dc as Dc, side as Number) as Number {
        return dc.getWidth() / 2 + LayoutUtils.scale(dc, (side == 0) ? -SIDE_X : SIDE_X);
    }

    // Region [x, y, w, h] of the value of side field 0 (left) or 1 (right), sized from the
    // value font: the room a value may use and its live heart rate clip.
    // Inputs: dc, sub-display box or null, side. Output: the rectangle.
    static function getSideValueClip(
        dc as Dc, subscreen as [Number, Number, Number, Number]?, side as Number
    ) as [Number, Number, Number, Number] {
        var halfW = LayoutUtils.scale(dc, SIDE_HALF_W);
        var h     = dc.getFontHeight(FontUtils.getLabel());
        return [getSideX(dc, side) - halfW, rowY(dc, ROW_SIDE_VALUE, subscreen) - h / 2,
            2 * halfW, h];
    }

    // Region [x, y, w, h] of field 3 (icon + value, centred): the room it may use and its
    // live heart rate clip. Inputs: dc, sub-display box or null. Output: the rectangle.
    static function getStatClip(dc as Dc, subscreen as [Number, Number, Number, Number]?)
        as [Number, Number, Number, Number] {
        var halfW = LayoutUtils.scale(dc, STAT_HALF_W);
        var h     = dc.getFontHeight(FontUtils.getSmall());
        return [dc.getWidth() / 2 - halfW, rowY(dc, ROW_STAT, subscreen) - h / 2,
            2 * halfW, h];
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

    // Widest field 4 may be: as getItemMaxWidth, and at the bottom between the ends of
    // the edge gauges. Inputs: dc, sub-display box or null. Output: pixels.
    static function getField4MaxWidth(
        dc as Dc, subscreen as [Number, Number, Number, Number]?
    ) as Number {
        var at = getField4Center(dc, subscreen);
        var w  = getItemMaxWidth(dc, at[1]);
        if (subscreen != null) { return w; }
        var byGauges = 2 * LayoutUtils.scale(dc, FIELD4_HALF_W);
        return (byGauges < w) ? byGauges : w;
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
        var byEdge = 2 * getClearHalfWidth(dc, y, FontUtils.getSmall());
        var byDesign = 2 * LayoutUtils.scale(dc, ITEM_HALF_W);
        return (byEdge < byDesign) ? byEdge : byDesign;
    }

    // Half-width from the screen centre that a line of text centred on row y may reach
    // inside the screen edge (at its corner farthest from the centre). The layout keeps
    // texts off the gauges (tests/test_minimal_layout.py).
    // Inputs: dc, centre y of the line, its font. Output: pixels (0 if none).
    static function getClearHalfWidth(dc as Dc, y as Number, font as Graphics.FontType)
        as Number {
        var r  = LayoutUtils.getScreenSize(dc) / 2 - 2;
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
