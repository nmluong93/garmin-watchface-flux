// Purpose: Stateless renderer for the Minimal face's date (accent), big HH:MM time and
// small seconds. CLAUDE.md ref: Section 2.1 — receives the SensorSnapshot, draws, returns.

import Toybox.Graphics;
import Toybox.Lang;

class MinimalTimeBlock {

    private const DAY_NAMES = ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY",
                               "FRIDAY", "SATURDAY"] as Array<String>;
    private const DAY_SHORT = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;

    function initialize() {}

    // Date above the time ("FRIDAY 04", or "FRI 04" when the seconds sit beside it), or
    // day and date in the sub-display on Instinct-style watches, then the time, and the
    // seconds when enabled.
    // Inputs: dc, snapshot, settings, sub-display box or null. Output: none.
    function draw(
        dc as Dc, snapshot as SensorSnapshot, settings as SettingsManager,
        subscreen as [Number, Number, Number, Number]?
    ) as Void {
        var cx  = dc.getWidth() / 2;
        var day = snapshot.dayOfMonth.format("%02d");
        var dow = MathUtils.clamp(snapshot.dayOfWeek - 1, 0, 6);
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(settings.getAccentColor(), Graphics.COLOR_TRANSPARENT);
        if (subscreen == null) {
            var dayName = settings.isSecondsEnabled() ? DAY_SHORT[dow] : DAY_NAMES[dow];
            dc.drawText(cx, dc.getHeight() / 2 + LayoutUtils.scale(dc, MinimalLayout.ROW_DATE),
                FontUtils.getSmall(), dayName + " " + day, center);
        } else {
            var sub = subscreen as [Number, Number, Number, Number];
            var sx  = sub[0] + sub[2] / 2;
            dc.drawText(sx, MinimalLayout.getSubDateLineY(dc, sub, 0), FontUtils.getSmall(),
                DAY_SHORT[dow], center);
            dc.drawText(sx, MinimalLayout.getSubDateLineY(dc, sub, 1), FontUtils.getSmall(),
                day, center);
        }
        drawTime(dc, snapshot, subscreen, 0, 0);
        if (settings.isSecondsEnabled()) {
            drawSeconds(dc, snapshot, subscreen);
        }
    }

    // The big white HH:MM (also the whole always-on screen, moved by dx, dy against
    // burn-in). Inputs: dc, snapshot, sub-display box or null, dx, dy. Output: none.
    function drawTime(
        dc as Dc, snapshot as SensorSnapshot, subscreen as [Number, Number, Number, Number]?,
        dx as Number, dy as Number
    ) as Void {
        var timeStr = snapshot.hour.format("%02d") + ":" + snapshot.minute.format("%02d");
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2 + dx,
            MinimalLayout.rowY(dc, MinimalLayout.ROW_TIME, subscreen) + dy,
            FontUtils.getTime(), timeStr,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Small grey seconds right of the date (under the date in a sub-display). Also the
    // per-second partial update (dc clipped to MinimalLayout.getSecondsClip, cleared by
    // the caller).
    // Inputs: dc, snapshot, sub-display box or null. Output: none.
    function drawSeconds(
        dc as Dc, snapshot as SensorSnapshot, subscreen as [Number, Number, Number, Number]?
    ) as Void {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(MinimalLayout.getSecondsX(dc, subscreen),
            MinimalLayout.getSecondsY(dc, subscreen),
            FontUtils.getSmall(), snapshot.second.format("%02d"),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Input: Gregorian day_of_week 1 (Sunday) .. 7. Output: full day name, clamped.
    function getDayName(dayOfWeek as Number) as String {
        return DAY_NAMES[MathUtils.clamp(dayOfWeek - 1, 0, 6)];
    }
}
