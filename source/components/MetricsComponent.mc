// Purpose: Stateless renderer for 4 configurable data fields (steps, HR, battery, etc.)
// CLAUDE.md ref: Section 2.1 — Stateless. Section 5 — fields driven by SettingsManager only.

import Toybox.Graphics;
import Toybox.Lang;

class MetricsComponent {

    function initialize() {}

    // Draw 4 data fields: two above the date, two below the time.
    // Which fields appear is fully controlled by SettingsManager — no hardcoding.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var w  = dc.getWidth();
        var h  = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;

        // Two fields above the date, two below the time. Each field is one line
        // ("BAT 85%") so it fits inside the ring on a 208x208 round screen.
        var dx    = 42;
        var yTop  = cy - 54;
        var yBot  = cy + 44;
        _drawField(dc, cx - dx, yTop, FIELD_STEPS,         snapshot);
        _drawField(dc, cx + dx, yTop, FIELD_HEART_RATE,    snapshot);
        _drawField(dc, cx - dx, yBot, FIELD_BATTERY,       snapshot);
        _drawField(dc, cx + dx, yBot, FIELD_NOTIFICATIONS, snapshot);
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    // Render a single data field: icon label + value.
    // Adding a new field: add a case here and in SettingsManager — nowhere else.
    private function _drawField(
        dc as Dc, x as Number, y as Number, fieldId as Number, snapshot as SensorSnapshot
    ) as Void {
        var label = "";
        var value = "";
        var color = Graphics.COLOR_WHITE;

        switch (fieldId) {
            case FIELD_STEPS:
                label = "STP";
                value = _formatSteps(snapshot.steps);
                color = 0x00BFFF;
                break;
            case FIELD_HEART_RATE:
                label = "HR";
                value = (snapshot.heartRate > 0) ? snapshot.heartRate.toString() : "--";
                color = 0xFF4040;
                break;
            case FIELD_CALORIES:
                label = "CAL";
                value = snapshot.calories.toString();
                color = 0xFF8C00;
                break;
            case FIELD_BATTERY:
                label = "BAT";
                value = snapshot.batteryPercent.toString() + "%";
                color = _batteryColor(snapshot.batteryPercent);
                break;
            case FIELD_FLOORS:
                label = "FLR";
                value = snapshot.floorsClimbed.toString();
                color = 0xAAAAAA;
                break;
            case FIELD_ACTIVE_MIN:
                label = "ACT";
                value = snapshot.activeMinutes.toString();
                color = 0x00FF7F;
                break;
            case FIELD_BODY_BATTERY:
                label = "BB";
                value = (snapshot.bodyBattery >= 0) ? snapshot.bodyBattery.toString() : "--";
                color = 0x9370DB;
                break;
            case FIELD_STRESS:
                label = "STR";
                value = (snapshot.stress >= 0) ? snapshot.stress.toString() : "--";
                color = 0xFF6347;
                break;
            case FIELD_SPO2:
                label = "O2";
                value = (snapshot.spo2 >= 0) ? snapshot.spo2.toString() + "%" : "--";
                color = 0x00CED1;
                break;
            case FIELD_NOTIFICATIONS:
                label = "NTF";
                value = snapshot.notificationCount.toString();
                color = 0xFFD700;
                break;
            case FIELD_SUNRISE:
                label = "UP";
                value = _formatMinutes(snapshot.sunriseMinutes);
                color = 0xFFD700;
                break;
            case FIELD_SUNSET:
                label = "DN";
                value = _formatMinutes(snapshot.sunsetMinutes);
                color = 0xFF8C00;
                break;
            case FIELD_NONE:
            default:
                return; // Nothing to draw
        }

        // Label (grey) right of centre-gap, value (colour) left-aligned after it.
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x - 2, y, Graphics.FONT_XTINY, label,
                    Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 2, y, Graphics.FONT_XTINY, value,
                    Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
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
