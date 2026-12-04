// Purpose: Stateless renderer for the data fields around the time (steps, HR, battery, etc.)
// CLAUDE.md ref: Section 2.1 — Stateless. Section 5 — fields driven by SettingsManager only.

import Toybox.Graphics;
import Toybox.Lang;

class MetricsComponent {

    // Layout grid (offsets from the screen centre), tuned for 208x208 round.
    // Side items hug a fixed centre gutter: icon next to the gutter, text outside it.
    public static const GUTTER     = 10;   // half-width of the empty centre gap
    public static const ICON_W     = 10;   // icon box width
    public static const COL_X      = 44;   // gauge centres
    public static const ROW_TOP    = -72;
    public static const ROW_UPPER1 = -52;
    public static const ROW_UPPER2 = -32;
    public static const ROW_DATE   = 34;
    public static const ROW_LOWER  = 56;
    public static const ROW_BOTTOM = 78;

    // Which side of the gutter a field sits on.
    public static const SIDE_LEFT   = -1;
    public static const SIDE_CENTER = 0;
    public static const SIDE_RIGHT  = 1;

    function initialize() {}

    // Draw the data fields around the time:
    //   battery (top) / field 1 | field 2 / [temperature] | field 3 /
    //   TIME / date / heart rate (gauge) | body battery (gauge) / field 4 (bottom).
    // Inputs: dc, the sensor snapshot, and settings (the user's field choices,
    // read only through SettingsManager getters per CLAUDE.md Section 2.3).
    function draw(dc as Dc, snapshot as SensorSnapshot, settings as SettingsManager) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        _drawField(dc, cx, cy + ROW_TOP,    SIDE_CENTER, FIELD_BATTERY,           snapshot);
        _drawField(dc, cx, cy + ROW_UPPER1, SIDE_LEFT,   settings.getDataField1(), snapshot);
        _drawField(dc, cx, cy + ROW_UPPER1, SIDE_RIGHT,  settings.getDataField2(), snapshot);
        _drawField(dc, cx, cy + ROW_UPPER2, SIDE_RIGHT,  settings.getDataField3(), snapshot);
        _drawField(dc, cx, cy + ROW_BOTTOM, SIDE_CENTER, settings.getDataField4(), snapshot);

        // Gauge values: number centred in the gauge, icon on the gutter side.
        _drawGaugeValue(dc, cx - COL_X, cy + ROW_LOWER, SIDE_LEFT,  FIELD_HEART_RATE,   snapshot);
        _drawGaugeValue(dc, cx + COL_X, cy + ROW_LOWER, SIDE_RIGHT, FIELD_BODY_BATTERY, snapshot);
    }

    // Draw `text` with an icon next to the centre gutter on the given side, or as a
    // centred icon+text group when side is SIDE_CENTER. Shared with WeatherComponent.
    static function drawSideItem(
        dc as Dc, cx as Number, y as Number, side as Number, iconId as Number, text as String
    ) as Void {
        var font = Graphics.FONT_XTINY;
        var vc   = Graphics.TEXT_JUSTIFY_VCENTER;
        if (side == SIDE_LEFT) {
            var iconX = cx - GUTTER - ICON_W / 2;
            DrawUtils.drawIcon(dc, iconX, y, iconId);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx - GUTTER - ICON_W - 3, y, font, text, Graphics.TEXT_JUSTIFY_RIGHT | vc);
        } else if (side == SIDE_RIGHT) {
            var iconX = cx + GUTTER + ICON_W / 2;
            DrawUtils.drawIcon(dc, iconX, y, iconId);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx + GUTTER + ICON_W + 3, y, font, text, Graphics.TEXT_JUSTIFY_LEFT | vc);
        } else {
            var textW = dc.getTextWidthInPixels(text, font);
            var left  = cx - (ICON_W + 3 + textW) / 2;
            DrawUtils.drawIcon(dc, left + ICON_W / 2, y, iconId);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(left + ICON_W + 3, y, font, text, Graphics.TEXT_JUSTIFY_LEFT | vc);
        }
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    // Render one field: pick its icon and compact value, then lay it out by side.
    // Adding a new field: add a case here and in SettingsManager — nowhere else.
    private function _drawField(
        dc as Dc, cx as Number, y as Number, side as Number, fieldId as Number,
        snapshot as SensorSnapshot
    ) as Void {
        var value  = _fieldValue(fieldId, snapshot);
        var iconId = _fieldIcon(fieldId);
        if (value == null) { return; }
        drawSideItem(dc, cx, y, side, iconId, value as String);
    }

    // Number centred inside a side gauge, icon just inside it towards the centre.
    private function _drawGaugeValue(
        dc as Dc, x as Number, y as Number, side as Number, fieldId as Number,
        snapshot as SensorSnapshot
    ) as Void {
        var value = _fieldValue(fieldId, snapshot);
        if (value == null) { return; }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_XTINY, value as String,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        // Icon on the open side of the gauge, facing the centre of the screen.
        var iconX = (side == SIDE_LEFT) ? x + 24 : x - 24;
        DrawUtils.drawIcon(dc, iconX, y, _fieldIcon(fieldId));
    }

    // Compact value text for a field, or null for FIELD_NONE / unknown ids.
    private function _fieldValue(fieldId as Number, snapshot as SensorSnapshot) as String? {
        switch (fieldId) {
            case FIELD_STEPS:         return snapshot.steps.toString();
            case FIELD_DISTANCE:      return (snapshot.distanceCm / 100000.0f).format("%.1f");
            case FIELD_HEART_RATE:
                return (snapshot.heartRate > 0) ? snapshot.heartRate.toString() : "--";
            case FIELD_CALORIES:      return snapshot.calories.toString();
            case FIELD_BATTERY:       return snapshot.batteryPercent.toString();
            case FIELD_FLOORS:        return snapshot.floorsClimbed.toString();
            case FIELD_ACTIVE_MIN:    return snapshot.activeMinutes.toString();
            case FIELD_BODY_BATTERY:
                return (snapshot.bodyBattery >= 0) ? snapshot.bodyBattery.toString() : "--";
            case FIELD_STRESS:
                return (snapshot.stress >= 0) ? snapshot.stress.toString() : "--";
            case FIELD_SPO2:
                return (snapshot.spo2 >= 0) ? snapshot.spo2.toString() + "%" : "--";
            case FIELD_NOTIFICATIONS: return snapshot.notificationCount.toString();
            case FIELD_SUNRISE:       return _formatMinutes(snapshot.sunriseMinutes);
            case FIELD_SUNSET:        return _formatMinutes(snapshot.sunsetMinutes);
        }
        return null;
    }

    // Icon id (DrawUtils.ICON_*) for a field.
    private function _fieldIcon(fieldId as Number) as Number {
        switch (fieldId) {
            case FIELD_STEPS:         return DrawUtils.ICON_STEPS;
            case FIELD_DISTANCE:      return DrawUtils.ICON_DISTANCE;
            case FIELD_HEART_RATE:    return DrawUtils.ICON_HEART;
            case FIELD_CALORIES:      return DrawUtils.ICON_FLAME;
            case FIELD_BATTERY:       return DrawUtils.ICON_BATTERY;
            case FIELD_BODY_BATTERY:  return DrawUtils.ICON_BOLT;
            case FIELD_NOTIFICATIONS: return DrawUtils.ICON_MAIL;
            case FIELD_SUNRISE:       return DrawUtils.ICON_SUN;
            case FIELD_SUNSET:        return DrawUtils.ICON_SUN;
            case FIELD_FLOORS:        return DrawUtils.ICON_STAIRS;
            case FIELD_ACTIVE_MIN:    return DrawUtils.ICON_TIMER;
            case FIELD_STRESS:        return DrawUtils.ICON_STRESS;
            case FIELD_SPO2:          return DrawUtils.ICON_DROP;
        }
        return DrawUtils.ICON_NONE;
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
