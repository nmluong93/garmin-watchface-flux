// Purpose: Stateless renderer for the data fields around the time (steps, HR, battery, etc.)
// CLAUDE.md ref: Section 2.1 — Stateless. Section 5 — fields driven by SettingsManager only.

import Toybox.Graphics;
import Toybox.Lang;

class MetricsComponent {

    // Layout grid (offsets from the screen centre) in 208 px design units; scaled to the
    // real screen with LayoutUtils.scale() at draw time. The rows reach out to the hairline
    // ring (StaticLayer) so the face fills the screen.
    // Side items are icon + text groups centred on a column on each side of the centre.
    public static const ICON_W       = 10;   // icon box width (times the icon zoom)
    public static const TEXT_GAP     = 3;    // space between an icon and its text
    public static const COL_UPPER1   = 30;   // centre of the field 1 / field 2 groups
    public static const COL_UPPER2   = 50;   // centre of the temperature / field 3 groups
    public static const GAUGE_ICON_X = 24;   // gauge icon offset from the gauge centre
    public static const COL_X        = 50;   // gauge centres
    public static const COL_GAUGE_TEXT = 40; // centre of a text field in a gauge's place
    public static const ROW_TOP      = -84;
    public static const ROW_UPPER1   = -65;
    public static const ROW_UPPER2   = -45;
    public static const ROW_DATE     = 40;
    public static const ROW_LOWER    = 61;
    public static const ROW_BOTTOM   = 82;

    // Which side of the centre a field sits on.
    public static const SIDE_LEFT   = -1;
    public static const SIDE_CENTER = 0;
    public static const SIDE_RIGHT  = 1;

    function initialize() {}

    // Draw the data fields around the time:
    //   battery (top) / field 1 | field 2 / [temperature] | field 3 /
    //   TIME / date / field 5 (left gauge) | field 6 (right gauge) / field 4 (bottom).
    // Inputs: dc, the sensor snapshot, settings (the user's field choices, read only
    // through SettingsManager getters per CLAUDE.md Section 2.3), and the sub-display box
    // [x, y, w, h] of Instinct-style watches or null. The sub-display covers the right
    // side of both upper rows there, so field 2 moves into it and field 3 is left out.
    function draw(
        dc as Dc, snapshot as SensorSnapshot, settings as SettingsManager,
        subscreen as [Number, Number, Number, Number]?
    ) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_TOP), SIDE_CENTER, 0, FIELD_BATTERY,
            snapshot, settings);
        _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_UPPER1), SIDE_LEFT, COL_UPPER1,
            settings.getDataField1(), snapshot, settings);
        if (subscreen == null) {
            _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_UPPER1), SIDE_RIGHT, COL_UPPER1,
                settings.getDataField2(), snapshot, settings);
        } else {
            _drawField(dc, subscreen[0] + subscreen[2] / 2, subscreen[1] + subscreen[3] / 2,
                SIDE_CENTER, 0, settings.getDataField2(), snapshot, settings);
        }
        if (subscreen == null) {
            _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_UPPER2), SIDE_RIGHT, COL_UPPER2,
                settings.getDataField3(), snapshot, settings);
        }
        _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_BOTTOM), SIDE_CENTER, 0,
            settings.getDataField4(), snapshot, settings);

        drawGaugeField(dc, snapshot, settings, SIDE_LEFT, settings.getDataField5());
        drawGaugeField(dc, snapshot, settings, SIDE_RIGHT, settings.getDataField6());
    }

    // One side gauge place (field 5 left, field 6 right). A field with a gauge
    // (RingComponent.hasGauge) shows its number centred in the gauge with the icon on the
    // side facing the centre; any other field shows as icon + text centred on
    // COL_GAUGE_TEXT (nearer the centre, so a wider text stays on round screens); None
    // shows nothing. Inputs: dc, snapshot, settings, SIDE_LEFT / SIDE_RIGHT,
    // field id. Output: none.
    function drawGaugeField(
        dc as Dc, snapshot as SensorSnapshot, settings as SettingsManager, side as Number,
        fieldId as Number
    ) as Void {
        if (fieldId == FIELD_NONE) { return; }
        var cx = dc.getWidth() / 2;
        var y  = dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_LOWER);
        if (RingComponent.hasGauge(fieldId)) {
            _drawGaugeValue(dc, cx + side * LayoutUtils.scale(dc, COL_X), y, side, fieldId,
                snapshot);
        } else {
            _drawField(dc, cx, y, side, COL_GAUGE_TEXT, fieldId, snapshot, settings);
        }
    }

    // Draw an icon + `text` group centred on the column `column` design px to the given side
    // of `cx` (SIDE_LEFT / SIDE_RIGHT), or centred on `cx` when side is SIDE_CENTER (column
    // is then ignored). Shared with WeatherComponent and the layout tests.
    // Inputs: dc, centre x, y, side, column (design px), icon id, text. Output: none.
    static function drawSideItem(
        dc as Dc, cx as Number, y as Number, side as Number, column as Number,
        iconId as Number, text as String
    ) as Void {
        var font  = FontUtils.getSmall();
        var iconW = ICON_W * LayoutUtils.getIconScale(dc);
        var gap   = LayoutUtils.scale(dc, TEXT_GAP);
        var left  = cx + side * LayoutUtils.scale(dc, column)
            - (iconW + gap + dc.getTextWidthInPixels(text, font)) / 2;
        DrawUtils.drawIcon(dc, left + iconW / 2, y, iconId);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + iconW + gap, y, font, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    // Render one field: pick its icon and compact value, then lay it out by side.
    // Adding a new field: add a case here and in SettingsManager — nowhere else.
    private function _drawField(
        dc as Dc, cx as Number, y as Number, side as Number, column as Number,
        fieldId as Number, snapshot as SensorSnapshot, settings as SettingsManager
    ) as Void {
        var value  = FieldFormatter.getFieldText(fieldId, snapshot, settings.getWeatherUnit(),
            settings.getSecondTimeZoneMinutes());
        var iconId = FieldFormatter.getFieldIcon(fieldId, snapshot);
        if (value == null) { return; }
        drawSideItem(dc, cx, y, side, column, iconId, value as String);
    }

    // Clip rectangle [x, y, w, h] around the heart rate number inside a side gauge.
    // Sized from the real font so 3 digits always fit; DynamicLayer redraws the gauge
    // under the same clip, so an overlap with the arc is repainted, never left blank.
    // Inputs: dc of the screen, SIDE_LEFT / SIDE_RIGHT. Output: the rectangle (allocated
    // once by BaseFace.onLayout).
    static function getHeartRateClip(dc as Dc, side as Number)
        as [Number, Number, Number, Number] {
        var font = FontUtils.getSmall();
        var w    = dc.getTextWidthInPixels("888", font) + 2;
        var h    = dc.getFontHeight(font);
        var x    = dc.getWidth() / 2 + side * LayoutUtils.scale(dc, COL_X);
        var y    = dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_LOWER);
        return [x - w / 2, y - h / 2, w, h];
    }

    // Redraw only the live heart rate number in the gauge on `side` (called from
    // onPartialUpdate with the dc clipped to getHeartRateClip(dc, side)).
    // Inputs: dc, the snapshot, SIDE_LEFT / SIDE_RIGHT.
    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot, side as Number) as Void {
        try {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            var x = dc.getWidth() / 2 + side * LayoutUtils.scale(dc, COL_X);
            var y = dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_LOWER);
            _drawGaugeValue(dc, x, y, side, FIELD_HEART_RATE, snapshot);
        } catch (ex instanceof Lang.Exception) {
            // Never let a draw throw (CLAUDE.md 6.2)
        }
    }

    // Number centred inside a side gauge, icon just inside it towards the centre.
    private function _drawGaugeValue(
        dc as Dc, x as Number, y as Number, side as Number, fieldId as Number,
        snapshot as SensorSnapshot
    ) as Void {
        var value = FieldFormatter.getFieldText(fieldId, snapshot, "C", 0);
        if (value == null) { return; }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, FontUtils.getSmall(), value as String,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        // Icon on the open side of the gauge, facing the centre of the screen.
        var offset = LayoutUtils.scale(dc, GAUGE_ICON_X);
        var iconX  = (side == SIDE_LEFT) ? x + offset : x - offset;
        DrawUtils.drawIcon(dc, iconX, y, FieldFormatter.getFieldIcon(fieldId, snapshot));
    }

    private function _batteryColor(pct as Number) as Number {
        if (pct <= 15) { return 0xFF2020; }  // Red: critical
        if (pct <= 30) { return 0xFF8C00; }  // Orange: low
        return 0x00C800;                      // Green: OK
    }
}
