// Purpose: Stateless renderer for the data fields around the time (steps, HR, battery, etc.)
// CLAUDE.md ref: Section 2.1 — Stateless. Section 5 — fields driven by SettingsManager only.

import Toybox.Graphics;
import Toybox.Lang;

class MetricsComponent {

    // Layout grid (offsets from the screen centre), tuned for 208x208 round.
    // Rows are 20 px apart above the time and below the date.
    public static const COL_X      = 44;
    public static const ROW_TOP    = -72;
    public static const ROW_UPPER1 = -52;
    public static const ROW_UPPER2 = -32;
    public static const ROW_DATE   = 34;
    public static const ROW_LOWER  = 60;
    public static const ROW_BOTTOM = 80;

    function initialize() {}

    // Draw the data fields around the time, compact values without labels:
    //   battery (top) / distance + calories / [weather] + notifications /
    //   TIME / HR + body battery beside the side gauges / steps (bottom).
    // Positions are tuned for a 208x208 round screen; all text is vertically centred.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        // Grid shared with WeatherComponent / DateComponent / RingComponent:
        // two columns at cx -/+ COL_X, rows ROW_* (see constants below).
        _drawField(dc, cx,         cy + ROW_TOP,    FIELD_BATTERY,       snapshot);
        _drawField(dc, cx - COL_X, cy + ROW_UPPER1, FIELD_DISTANCE,      snapshot);
        _drawField(dc, cx + COL_X, cy + ROW_UPPER1, FIELD_CALORIES,      snapshot);
        _drawField(dc, cx + COL_X, cy + ROW_UPPER2, FIELD_NOTIFICATIONS, snapshot);
        _drawField(dc, cx - COL_X, cy + ROW_LOWER,  FIELD_HEART_RATE,    snapshot);
        _drawField(dc, cx + COL_X, cy + ROW_LOWER,  FIELD_BODY_BATTERY,  snapshot);
        _drawField(dc, cx,         cy + ROW_BOTTOM, FIELD_STEPS,         snapshot);
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    // Render a single data field as one compact value (unit suffix where useful).
    // Adding a new field: add a case here and in SettingsManager — nowhere else.
    private function _drawField(
        dc as Dc, x as Number, y as Number, fieldId as Number, snapshot as SensorSnapshot
    ) as Void {
        var value = "";
        var color = Graphics.COLOR_WHITE;

        switch (fieldId) {
            case FIELD_STEPS:
                value = snapshot.steps.toString();
                break;
            case FIELD_DISTANCE:
                value = (snapshot.distanceCm / 100000.0f).format("%.1f") + "km";
                break;
            case FIELD_HEART_RATE:
                value = (snapshot.heartRate > 0) ? snapshot.heartRate.toString() : "--";
                break;
            case FIELD_CALORIES:
                value = snapshot.calories.toString() + "kc";
                break;
            case FIELD_BATTERY:
                // Icon + value centred as one group around x.
                _drawBatteryIcon(dc, x - 12, y, snapshot.batteryPercent);
                value = snapshot.batteryPercent.toString();
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                dc.drawText(x + 2, y, Graphics.FONT_XTINY, value,
                            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
                return;
            case FIELD_FLOORS:
                value = snapshot.floorsClimbed.toString() + "fl";
                break;
            case FIELD_ACTIVE_MIN:
                value = snapshot.activeMinutes.toString() + "m";
                break;
            case FIELD_BODY_BATTERY:
                value = (snapshot.bodyBattery >= 0) ? snapshot.bodyBattery.toString() : "--";
                break;
            case FIELD_STRESS:
                value = (snapshot.stress >= 0) ? snapshot.stress.toString() : "--";
                break;
            case FIELD_SPO2:
                value = (snapshot.spo2 >= 0) ? snapshot.spo2.toString() + "%" : "--";
                break;
            case FIELD_NOTIFICATIONS:
                value = snapshot.notificationCount.toString() + " msg";
                break;
            case FIELD_SUNRISE:
                value = _formatMinutes(snapshot.sunriseMinutes);
                break;
            case FIELD_SUNSET:
                value = _formatMinutes(snapshot.sunsetMinutes);
                break;
            case FIELD_NONE:
            default:
                return; // Nothing to draw
        }

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_XTINY, value, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Small battery outline (16x9) with a fill proportional to charge.
    private function _drawBatteryIcon(dc as Dc, x as Number, y as Number, pct as Number) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawRectangle(x - 8, y - 4, 15, 9);
        dc.fillRectangle(x + 7, y - 2, 2, 5);
        var fillW = (11 * MathUtils.clamp(pct, 0, 100)) / 100;
        if (fillW > 0) {
            dc.fillRectangle(x - 6, y - 2, fillW, 5);
        }
    }

    private function _formatSteps(steps as Number) as String {
        if (steps >= 10000) { return (steps / 1000.0f).format("%.1f") + "k"; }
        return steps.toString();
    }

    private function _formatMinutes(totalMin as Number) as String {
        if (totalMin < 0) { return "--:--"; }
        var h = totalMin / 60;
        var m = totalMin % 60;
        return h.format("%02d") + ":" + m.format("%02d");
    }

    private function _batteryColor(pct as Number) as Number {
        if (pct <= 15) { return 0xFF2020; }  // Red: critical
        if (pct <= 30) { return 0xFF8C00; }  // Orange: low
        return 0x00C800;                      // Green: OK
    }
}
