// Purpose: Stateless renderer for the Minimal face's date (accent) and big HH:MM time.
// CLAUDE.md ref: Section 2.1 — receives the SensorSnapshot, draws, returns. No state.

import Toybox.Graphics;
import Toybox.Lang;

class MinimalTimeBlock {

    private const DAY_NAMES = ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY",
                               "FRIDAY", "SATURDAY"] as Array<String>;
    private const DAY_SHORT = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;

    function initialize() {}

    // Date above the time ("FRIDAY 04"), or day and date in the sub-display on Instinct-
    // style watches, and the time below it. Inputs: dc, snapshot, sub-display box or null.
    function draw(
        dc as Dc, snapshot as SensorSnapshot, subscreen as [Number, Number, Number, Number]?
    ) as Void {
        var cx  = dc.getWidth() / 2;
        var day = snapshot.dayOfMonth.format("%02d");
        var dow = MathUtils.clamp(snapshot.dayOfWeek - 1, 0, 6);
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(MinimalLayout.COLOR_ACCENT, Graphics.COLOR_TRANSPARENT);
        if (subscreen == null) {
            dc.drawText(cx, MinimalLayout.rowY(dc, MinimalLayout.ROW_DATE, null),
                FontUtils.getSmall(), DAY_NAMES[dow] + " " + day, center);
        } else {
            var sub  = subscreen as [Number, Number, Number, Number];
            var sx   = sub[0] + sub[2] / 2;
            var sy   = sub[1] + sub[3] / 2;
            var half = dc.getFontHeight(FontUtils.getSmall()) / 2 + 1;
            dc.drawText(sx, sy - half, FontUtils.getSmall(), DAY_SHORT[dow], center);
            dc.drawText(sx, sy + half, FontUtils.getSmall(), day, center);
        }
        drawTime(dc, snapshot, subscreen);
    }

    // The big white HH:MM (also the whole always-on screen). Inputs: dc, snapshot,
    // sub-display box or null. Output: none.
    function drawTime(
        dc as Dc, snapshot as SensorSnapshot, subscreen as [Number, Number, Number, Number]?
    ) as Void {
        var timeStr = snapshot.hour.format("%02d") + ":" + snapshot.minute.format("%02d");
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, MinimalLayout.rowY(dc, MinimalLayout.ROW_TIME, subscreen),
            FontUtils.getTime(), timeStr,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Input: Gregorian day_of_week 1 (Sunday) .. 7. Output: full day name, clamped.
    function getDayName(dayOfWeek as Number) as String {
        return DAY_NAMES[MathUtils.clamp(dayOfWeek - 1, 0, 6)];
    }
}
