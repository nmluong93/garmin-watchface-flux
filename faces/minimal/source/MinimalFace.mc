// Purpose: The Minimal face ("Zone arcs"): accent date, big time, fields 1 and 2 as big
// values beside their edge gauges (heart rate zones, or progress), field 3 under them,
// weather on top and field 4 at the bottom.
// CLAUDE.md ref: Section 2.1 — extends BaseFace (shared lifecycle); everything is drawn
// from the SensorSnapshot by stateless renderers (the gauges change with the data, so
// there is no static art to cache).

import Toybox.Graphics;
import Toybox.Lang;

class MinimalFace extends BaseFace {

    private var _timeBlock as MinimalTimeBlock;
    private var _weatherAt as [Number, Number] = [0, 0];
    private var _field4At  as [Number, Number] = [0, 0];
    private var _weatherW  as Number = 0;
    private var _field4W   as Number = 0;
    private var _statY     as Number = 0;
    private var _statW     as Number = 0;
    private var _sideIconY as Number = 0;
    private var _sideValueY as Number = 0;
    private var _sideW     as Number = 0;

    // Input: the shared settings (read only through its getters).
    function initialize(settings as SettingsManager) {
        BaseFace.initialize(settings);
        _timeBlock = new MinimalTimeBlock();
    }

    // Rajdhani fonts (same family as Flux) for this screen size (faces/minimal/resources-fonts):
    // the time, the small text, and the side values (FontUtils' third, "label" slot).
    function loadFonts() as Void {
        FontUtils.load(Rez.Fonts.MinimalTime, Rez.Fonts.MinimalSmall, Rez.Fonts.MinimalValue);
    }

    // Positions that depend only on the screen, computed once.
    function layout(dc as Dc) as Void {
        _weatherAt = MinimalLayout.getWeatherCenter(dc, _subscreen);
        _field4At  = MinimalLayout.getField4Center(dc, _subscreen);
        _weatherW  = MinimalLayout.getItemMaxWidth(dc, _weatherAt[1]);
        _field4W   = MinimalLayout.getField4MaxWidth(dc, _subscreen);
        _statY     = MinimalLayout.rowY(dc, MinimalLayout.ROW_STAT, _subscreen);
        _statW     = 2 * LayoutUtils.scale(dc, MinimalLayout.STAT_HALF_W);
        _sideIconY = MinimalLayout.rowY(dc, MinimalLayout.ROW_SIDE_ICON, _subscreen);
        _sideValueY = MinimalLayout.rowY(dc, MinimalLayout.ROW_SIDE_VALUE, _subscreen);
        _sideW     = 2 * LayoutUtils.scale(dc, MinimalLayout.SIDE_HALF_W);
    }

    // The gauges follow the data, so nothing is cached as a bitmap.
    function useStaticCache() as Boolean {
        return false;
    }

    // Weather, date, time, seconds, the edge gauges, fields 1 and 2 beside them, field 3
    // and field 4.
    function drawDynamic(dc as Dc, snapshot as SensorSnapshot) as Void {
        if (_settings.isWeatherEnabled()) {
            MinimalIconText.draw(dc, _weatherAt[0], _weatherAt[1],
                FieldFormatter.conditionIcon(snapshot.garminCondition),
                FieldFormatter.formatWeatherTemp(snapshot, _settings.getWeatherUnit()),
                _weatherW, Graphics.COLOR_WHITE);
        }
        _timeBlock.draw(dc, snapshot, _settings, _subscreen);
        MinimalGauges.draw(dc, snapshot, _settings.getDataField1(), _settings.getDataField2(),
            _settings.getAccentColor());
        _drawSide(dc, snapshot, 0, true);
        _drawSide(dc, snapshot, 1, true);
        _drawStat(dc, snapshot);
        var field4 = _settings.getDataField4();
        var text = FieldFormatter.getFieldText(field4, snapshot, _settings.getWeatherUnit(),
            _settings.getSecondTimeZoneMinutes());
        if (text != null) {
            MinimalIconText.draw(dc, _field4At[0], _field4At[1],
                FieldFormatter.getFieldIcon(field4, snapshot), text as String, _field4W,
                MinimalLayout.COLOR_DIM);
        }
    }

    // CLAUDE.md Section 4.1: always-on is the white time only, shifted by (dx, dy).
    function drawAod(dc as Dc, snapshot as SensorSnapshot, dx as Number, dy as Number)
        as Void {
        _timeBlock.drawTime(dc, snapshot, _subscreen, dx, dy);
    }

    // Seconds digits right of the date.
    function getSecondsClip(dc as Dc) as [Number, Number, Number, Number]? {
        return MinimalLayout.getSecondsClip(dc, _subscreen);
    }

    // The values of fields 1 and 2 and field 3 may each show the heart rate (settings).
    function getHeartRateClips(dc as Dc) as Array {
        return [MinimalLayout.getSideValueClip(dc, _subscreen, 0),
            MinimalLayout.getSideValueClip(dc, _subscreen, 1),
            MinimalLayout.getStatClip(dc, _subscreen)];
    }

    // Seconds, dc clipped: clear the region, then draw.
    function drawSeconds(dc as Dc, snapshot as SensorSnapshot) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        _timeBlock.drawSeconds(dc, snapshot, _subscreen);
    }

    // Region `index` (0 field 1, 1 field 2, 2 field 3) shows the live heart rate only if
    // its field setting says so.
    function isHeartRateShown(index as Number) as Boolean {
        return getField(_settings, index) == FIELD_HEART_RATE;
    }

    // Live heart rate in region `index` (dc clipped to the value, so the gauges and icons
    // around it stay as drawn this minute).
    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot, index as Number) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (index < 2) {
            _drawSide(dc, snapshot, index, false);
        } else {
            _drawStat(dc, snapshot);
        }
    }

    // The data field of region 0 (field 1), 1 (field 2) or 2 (field 3).
    // Inputs: settings, region. Output: FIELD_* id.
    static function getField(settings as SettingsManager, index as Number) as Number {
        if (index == 0) { return settings.getDataField1(); }
        if (index == 1) { return settings.getDataField2(); }
        return settings.getDataField3();
    }

    // Field 1 (side 0, left) or 2 (side 1, right): icon over a big value; a heart rate
    // value takes its zone colour. Inputs: dc, snapshot, side, whether to draw the icon.
    private function _drawSide(
        dc as Dc, snapshot as SensorSnapshot, side as Number, withIcon as Boolean
    ) as Void {
        var field = getField(_settings, side);
        var text = FieldFormatter.getCompactText(field, snapshot, _settings.getWeatherUnit(),
            _settings.getSecondTimeZoneMinutes());
        if (text == null) { return; }
        var x = MinimalLayout.getSideX(dc, side);
        if (withIcon) {
            DrawUtils.drawIcon(dc, x, _sideIconY, FieldFormatter.getFieldIcon(field, snapshot));
        }
        var color = Graphics.COLOR_WHITE;
        if (field == FIELD_HEART_RATE) {
            color = MinimalLayout.getZoneColor(
                MinimalLayout.getHeartRateZone(snapshot.heartRate, snapshot.heartRateZones));
        }
        var font = FontUtils.getLabel();
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, _sideValueY, font,
            MinimalIconText.fitText(dc, text as String, font, _sideW),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Field 3: icon + compact value, centred under the side fields.
    // Inputs: dc, snapshot. Output: none.
    private function _drawStat(dc as Dc, snapshot as SensorSnapshot) as Void {
        var field = _settings.getDataField3();
        var text = FieldFormatter.getCompactText(field, snapshot, _settings.getWeatherUnit(),
            _settings.getSecondTimeZoneMinutes());
        if (text == null) { return; }
        MinimalIconText.draw(dc, dc.getWidth() / 2, _statY,
            FieldFormatter.getFieldIcon(field, snapshot), text as String, _statW,
            MinimalLayout.COLOR_DIM);
    }
}
