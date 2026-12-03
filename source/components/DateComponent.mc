// Purpose: Stateless renderer for date — day of week, day, month.
// CLAUDE.md ref: Section 2.1 — Stateless; receives SensorSnapshot, draws, returns.

import Toybox.Graphics;
import Toybox.Lang;

class DateComponent {

    private const DAY_NAMES   = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    private const MONTH_NAMES = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN",
                                 "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];

    function initialize() {}

    // Draw "WED 03 DEC" just above the time.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        var dow   = getDayName(snapshot.dayOfWeek);
        var day   = snapshot.dayOfMonth.format("%02d");
        var month = getMonthName(snapshot.month);

        var dateStr = dow + " " + day + " " + month;

        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - 32, Graphics.FONT_TINY, dateStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Input: Gregorian day_of_week, 1 (Sunday) .. 7 (Saturday).
    // Output: 3-letter day name; out-of-range input is clamped, never throws.
    function getDayName(dayOfWeek as Number) as String {
        return DAY_NAMES[MathUtils.clamp(dayOfWeek - 1, 0, 6)];
    }

    // Input: Gregorian month, 1 (January) .. 12 (December).
    // Output: 3-letter month name; out-of-range input is clamped, never throws.
    function getMonthName(month as Number) as String {
        return MONTH_NAMES[MathUtils.clamp(month - 1, 0, 11)];
    }
}
