// Purpose: Stateless renderer for 4 configurable data fields (steps, HR, battery, etc.)
// CLAUDE.md ref: Section 2.1 — Stateless. Section 5 — fields driven by SettingsManager only.

import Toybox.Graphics;
import Toybox.Lang;

class MetricsComponent {

    function initialize() {}

    // Draw 4 data fields in a 2x2 grid below the date.
    // Which fields appear is fully controlled by SettingsManager — no hardcoding.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var w  = dc.getWidth();
        var h  = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;

        // 2x2 grid positions
        var positions = [
            [cx - 55, cy + 60],  // bottom-left
            [cx + 55, cy + 60],  // bottom-right
            [cx - 55, cy + 90],  // lower-left
            [cx + 55, cy + 90],  // lower-right
        ];

        var fields = [
            snapshot,  // field1 value resolved in _drawField
            snapshot,
            snapshot,
            snapshot,
        ];
        // Fields drawn individually so each can be extended independently
        _drawField(dc, positions[0][0], positions[0][1], SettingsManager.FIELD_STEPS,         snapshot);
        _drawField(dc, positions[1][0], positions[1][1], SettingsManager.FIELD_HEART_RATE,    snapshot);
        _drawField(dc, positions[2][0], positions[2][1], SettingsManager.FIELD_BATTERY,       snapshot);
        _drawField(dc, positions[3][0], positions[3][1], SettingsManager.FIELD_NOTIFICATIONS, snapshot);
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
            case SettingsManager.FIELD_STEPS:
                label = "STP";
                value = _formatSteps(snapshot.steps);
                color = 0x00BFFF;
                break;
            case SettingsManager.FIELD_HEART_RATE:
                label = "HR";
                value = (snapshot.heartRate > 0) ? snapshot.heartRate.toString() : "--";
                color = 0xFF4040;
                break;
            case SettingsManager.FIELD_CALORIES:
                label = "CAL";
                value = snapshot.calories.toString();
                color = 0xFF8C00;
                break;
            case SettingsManager.FIELD_BATTERY:
                label = "BAT";
                value = snapshot.batteryPercent.toString() + "%";
                color = _batteryColor(snapshot.batteryPercent);
                break;
            case SettingsManager.FIELD_FLOORS:
                label = "FLR";
                value = snapshot.floorsClimbed.toString();
                color = 0xAAAAAA;
                break;
            case SettingsManager.FIELD_ACTIVE_MIN:
                label = "ACT";
                value = snapshot.activeMinutes.toString();
                color = 0x00FF7F;
                break;
            case SettingsManager.FIELD_BODY_BATTERY:
                label = "BB";
                value = (snapshot.bodyBattery >= 0) ? snapshot.bodyBattery.toString() : "--";
                color = 0x9370DB;
                break;
            case SettingsManager.FIELD_STRESS:
                label = "STR";
                value = (snapshot.stress >= 0) ? snapshot.stress.toString() : "--";
                color = 0xFF6347;
                break;
            case SettingsManager.FIELD_SPO2:
                label = "O2";
                value = (snapshot.spo2 >= 0) ? snapshot.spo2.toString() + "%" : "--";
                color = 0x00CED1;
                break;
            case SettingsManager.FIELD_NOTIFICATIONS:
                label = "NTF";
                value = snapshot.notificationCount.toString();
                color = 0xFFD700;
                break;
            case SettingsManager.FIELD_SUNRISE:
                label = "UP";
                value = _formatMinutes(snapshot.sunriseMinutes);
                color = 0xFFD700;
                break;
            case SettingsManager.FIELD_SUNSET:
                label = "DN";
                value = _formatMinutes(snapshot.sunsetMinutes);
                color = 0xFF8C00;
                break;
            case SettingsManager.FIELD_NONE:
            default:
                return; // Nothing to draw
        }

        dc.setColor(0x777777, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + 14, Graphics.FONT_TINY, value, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function _formatSteps(steps as Number) as String {
        if (steps >= 10000) { return (steps / 1000).format("%.1f") + "k"; }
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
