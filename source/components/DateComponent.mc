// Purpose: Stateless renderer for date — day of week, day, month.
// CLAUDE.md ref: Section 2.1 — Stateless; receives SensorSnapshot, draws, returns.

import Toybox.Graphics;
import Toybox.Lang;

class DateComponent {

    private const DAY_NAMES   = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    private const MONTH_NAMES = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN",
                                 "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];

    function initialize() {}

    // Draw "WED 03 DEC" below the time.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        // Gregorian day_of_week is 1 (Sunday) .. 7 (Saturday); month is 1 .. 12.
        var dow   = DAY_NAMES[MathUtils.clamp(snapshot.dayOfWeek - 1, 0, 6)];
        var day   = snapshot.dayOfMonth.format("%02d");
        var month = MONTH_NAMES[MathUtils.clamp(snapshot.month - 1, 0, 11)];

        var dateStr = dow + " " + day + " " + month;

        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy + 20, Graphics.FONT_TINY, dateStr, Graphics.TEXT_JUSTIFY_CENTER);
    }
}
