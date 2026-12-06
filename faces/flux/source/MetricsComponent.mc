// Purpose: Stateless renderer for the data fields around the time (steps, HR, battery, etc.)
// CLAUDE.md ref: Section 2.1 — Stateless. Section 5 — fields driven by SettingsManager only.

import Toybox.Graphics;
import Toybox.Lang;

class MetricsComponent {

    // Layout grid (offsets from the screen centre) in 208 px design units; scaled to the
    // real screen with LayoutUtils.scale() at draw time.
    // Side items hug a fixed centre gutter: icon next to the gutter, text outside it.
    public static const GUTTER       = 10;   // half-width of the empty centre gap
    public static const ICON_W       = 10;   // icon box width (times the icon zoom)
    public static const TEXT_GAP     = 3;    // space between an icon and its text
    public static const GAUGE_ICON_X = 24;   // gauge icon offset from the gauge centre
    public static const COL_X        = 44;   // gauge centres
    public static const ROW_TOP      = -72;
    public static const ROW_UPPER1   = -52;
    public static const ROW_UPPER2   = -32;
    public static const ROW_DATE     = 34;
    public static const ROW_LOWER    = 56;
    public static const ROW_BOTTOM   = 78;

    // Which side of the gutter a field sits on.
    public static const SIDE_LEFT   = -1;
    public static const SIDE_CENTER = 0;
    public static const SIDE_RIGHT  = 1;

    function initialize() {}

    // Draw the data fields around the time:
    //   battery (top) / field 1 | field 2 / [temperature] | field 3 /
    //   TIME / date / heart rate (gauge) | body battery (gauge) / field 4 (bottom).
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

        _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_TOP), SIDE_CENTER, FIELD_BATTERY,
            snapshot, settings);
        _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_UPPER1), SIDE_LEFT,
            settings.getDataField1(), snapshot, settings);
        if (subscreen == null) {
            _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_UPPER1), SIDE_RIGHT,
                settings.getDataField2(), snapshot, settings);
        } else {
            _drawField(dc, subscreen[0] + subscreen[2] / 2, subscreen[1] + subscreen[3] / 2,
                SIDE_CENTER, settings.getDataField2(), snapshot, settings);
        }
        if (subscreen == null) {
            _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_UPPER2), SIDE_RIGHT,
                settings.getDataField3(), snapshot, settings);
        }
        _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_BOTTOM), SIDE_CENTER,
            settings.getDataField4(), snapshot, settings);

        // Gauge values: number centred in the gauge, icon on the gutter side.
        var colX   = LayoutUtils.scale(dc, COL_X);
        var gaugeY = cy + LayoutUtils.scale(dc, ROW_LOWER);
        _drawGaugeValue(dc, cx - colX, gaugeY, SIDE_LEFT, FIELD_HEART_RATE, snapshot);
        _drawGaugeValue(dc, cx + colX, gaugeY, SIDE_RIGHT, FIELD_BODY_BATTERY, snapshot);
    }

    // Draw `text` with an icon next to the centre gutter on the given side, or as a
    // centred icon+text group when side is SIDE_CENTER. Shared with WeatherComponent.
    static function drawSideItem(
        dc as Dc, cx as Number, y as Number, side as Number, iconId as Number, text as String
    ) as Void {
        var font   = FontUtils.getSmall();
        var just   = Graphics.TEXT_JUSTIFY_VCENTER;
        var gutter = LayoutUtils.scale(dc, GUTTER);
        var iconW  = ICON_W * LayoutUtils.getIconScale(dc);
        var gap    = LayoutUtils.scale(dc, TEXT_GAP);
        var iconX;
        var textX;
        if (side == SIDE_LEFT) {
            iconX = cx - gutter - iconW / 2;
            textX = cx - gutter - iconW - gap;
            just |= Graphics.TEXT_JUSTIFY_RIGHT;
        } else if (side == SIDE_RIGHT) {
            iconX = cx + gutter + iconW / 2;
            textX = cx + gutter + iconW + gap;
            just |= Graphics.TEXT_JUSTIFY_LEFT;
        } else {
            var left = cx - (iconW + gap + dc.getTextWidthInPixels(text, font)) / 2;
            iconX = left + iconW / 2;
            textX = left + iconW + gap;
            just |= Graphics.TEXT_JUSTIFY_LEFT;
        }
        DrawUtils.drawIcon(dc, iconX, y, iconId);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(textX, y, font, text, just);
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    // Render one field: pick its icon and compact value, then lay it out by side.
    // Adding a new field: add a case here and in SettingsManager — nowhere else.
    private function _drawField(
        dc as Dc, cx as Number, y as Number, side as Number, fieldId as Number,
        snapshot as SensorSnapshot, settings as SettingsManager
    ) as Void {
        var value  = FieldFormatter.getFieldText(fieldId, snapshot, settings.getWeatherUnit(),
            settings.getSecondTimeZoneMinutes());
        var iconId = FieldFormatter.getFieldIcon(fieldId, snapshot);
        if (value == null) { return; }
        drawSideItem(dc, cx, y, side, iconId, value as String);
    }

    // Clip rectangle [x, y, w, h] around the heart rate number inside the left gauge.
    // Sized from the real font so 3 digits always fit; DynamicLayer redraws the gauge
    // under the same clip, so an overlap with the arc is repainted, never left blank.
    // Input: dc of the screen. Output: the rectangle (allocated once by FluxView.onLayout).
    static function getHeartRateClip(dc as Dc) as [Number, Number, Number, Number] {
        var font = FontUtils.getSmall();
        var w    = dc.getTextWidthInPixels("888", font) + 2;
        var h    = dc.getFontHeight(font);
        var x    = dc.getWidth() / 2 - LayoutUtils.scale(dc, COL_X);
        var y    = dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_LOWER);
        return [x - w / 2, y - h / 2, w, h];
    }

    // Redraw only the live heart rate number (called from onPartialUpdate with the dc
    // clipped to getHeartRateClip). Inputs: dc and the snapshot.
    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot) as Void {
        try {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            var x = dc.getWidth() / 2 - LayoutUtils.scale(dc, COL_X);
            var y = dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_LOWER);
            _drawGaugeValue(dc, x, y, SIDE_LEFT, FIELD_HEART_RATE, snapshot);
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
