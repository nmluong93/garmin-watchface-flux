// Purpose: Stateless renderer for time (HH:MM), seconds, and AOD time.
// CLAUDE.md ref: Section 2.1 — Stateless; receives SensorSnapshot, draws, returns. No state stored.

import Toybox.Graphics;
import Toybox.Lang;

class TimeComponent {

    function initialize() {}

    // Draw HH:MM in the center of the watch face.
    // dc and snapshot are the only inputs — no Garmin API calls here.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        var hour   = snapshot.hour.format("%02d");
        var minute = snapshot.minute.format("%02d");
        var timeStr = hour + ":" + minute;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy + 4, Graphics.FONT_NUMBER_MEDIUM, timeStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Draw seconds — called in onPartialUpdate() with a clipped dc.
    // CLAUDE.md Section 4.1: only the seconds region is redrawn here.
    function drawSeconds(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        // Clear only the clipped seconds region
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var secStr = snapshot.second.format("%02d");
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + 78, cy + 26, Graphics.FONT_XTINY, secStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // AOD draw: white time on black, no seconds, no color.
    // CLAUDE.md Section 4.1: minimal pixels for AMOLED power saving.
    function drawAod(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        var timeStr = snapshot.hour.format("%02d") + ":" + snapshot.minute.format("%02d");
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy + 4, Graphics.FONT_NUMBER_MEDIUM, timeStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
