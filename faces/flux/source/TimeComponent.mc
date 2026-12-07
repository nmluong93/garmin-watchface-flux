// Purpose: Stateless renderer for time (HH:MM), seconds, and AOD time.
// CLAUDE.md ref: Section 2.1 — Stateless; receives SensorSnapshot, draws, returns. No state stored.

import Toybox.Graphics;
import Toybox.Lang;

class TimeComponent {

    // Seconds position in 208 px design units, from the screen centre.
    public static const SECONDS_X = 68;
    public static const SECONDS_Y = 40;

    function initialize() {}

    // Clip rectangle [x, y, w, h] around the seconds digits, sized from the real font.
    // Input: dc of the screen. Output: the rectangle (allocated once by FluxView.onLayout).
    static function getSecondsClip(dc as Dc) as [Number, Number, Number, Number] {
        var font = FontUtils.getSmall();
        var w    = dc.getTextWidthInPixels("88", font) + 4;
        var h    = dc.getFontHeight(font);
        var x    = dc.getWidth() / 2 + LayoutUtils.scale(dc, SECONDS_X);
        var y    = dc.getHeight() / 2 + LayoutUtils.scale(dc, SECONDS_Y);
        return [x - w / 2, y - h / 2, w, h];
    }

    // Draw HH:MM in the center of the watch face.
    // dc and snapshot are the only inputs — no Garmin API calls here.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        var hour   = snapshot.hour.format("%02d");
        var minute = snapshot.minute.format("%02d");
        var timeStr = hour + ":" + minute;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, FontUtils.getTime(), timeStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Seconds are also drawn on the full update so they show between partial updates.
        _drawSecondsText(dc, cx, cy, snapshot);
    }

    // Draw seconds — called in onPartialUpdate() with a clipped dc.
    // CLAUDE.md Section 4.1: only the seconds region is redrawn here.
    function drawSeconds(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        // Clear only the clipped seconds region
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        _drawSecondsText(dc, cx, cy, snapshot);
    }

    // AOD draw: white time on black, no seconds, no color, in the always-on font.
    // CLAUDE.md Section 4.1: minimal pixels for AMOLED power saving.
    function drawAod(dc as Dc, snapshot as SensorSnapshot, dx as Number, dy as Number)
        as Void {
        var cx = dc.getWidth() / 2 + dx;
        var cy = dc.getHeight() / 2 + dy;

        var timeStr = snapshot.hour.format("%02d") + ":" + snapshot.minute.format("%02d");
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, FontUtils.getAod(), timeStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Small seconds digits at the lower right of the time (inside the partial-update clip).
    private function _drawSecondsText(
        dc as Dc, cx as Number, cy as Number, snapshot as SensorSnapshot
    ) as Void {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        var x = cx + LayoutUtils.scale(dc, SECONDS_X);
        var y = cy + LayoutUtils.scale(dc, SECONDS_Y);
        dc.drawText(x, y, FontUtils.getSmall(), snapshot.second.format("%02d"),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
