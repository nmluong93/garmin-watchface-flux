// Purpose: The Minimal face ("Heart focus"): accent date, big time, field 1 (heart rate)
// as the hero with its zone bar, fields 2 and 3 as icon stats, weather and field 4, inside
// a 12-tick ring.
// CLAUDE.md ref: Section 2.1 — extends BaseFace (shared lifecycle); the tick ring is the
// cached static art, the rest is drawn from the SensorSnapshot by stateless renderers.

import Toybox.Graphics;
import Toybox.Lang;

class MinimalFace extends BaseFace {

    private var _timeBlock as MinimalTimeBlock;
    private var _weatherAt as [Number, Number] = [0, 0];
    private var _field4At  as [Number, Number] = [0, 0];
    private var _weatherW  as Number = 0;
    private var _field4W   as Number = 0;
    private var _statsY    as Number = 0;
    private var _statW     as Number = 0;

    // Input: the shared settings (read only through its getters).
    function initialize(settings as SettingsManager) {
        BaseFace.initialize(settings);
        _timeBlock = new MinimalTimeBlock();
    }

    // Rajdhani fonts (same family as Flux) for this screen size (faces/minimal/resources-fonts):
    // the time, the small text, and the big hero value (FontUtils' third, "label" slot).
    function loadFonts() as Void {
        FontUtils.load(Rez.Fonts.MinimalTime, Rez.Fonts.MinimalSmall, Rez.Fonts.MinimalHero);
    }

    // Positions that depend only on the screen, computed once.
    function layout(dc as Dc) as Void {
        _weatherAt = MinimalLayout.getWeatherCenter(dc, _subscreen);
        _field4At  = MinimalLayout.getField4Center(dc, _subscreen);
        _weatherW  = MinimalLayout.getItemMaxWidth(dc, _weatherAt[1]);
        _field4W   = MinimalLayout.getItemMaxWidth(dc, _field4At[1]);
        _statsY    = MinimalLayout.rowY(dc, MinimalLayout.ROW_STATS, _subscreen);
        _statW     = 2 * LayoutUtils.scale(dc, MinimalLayout.STAT_HALF_W);
    }

    // Cache the ring in the graphics pool (API 4+). On API 3.x watches the 60 lines are
    // drawn directly once a minute, so the small app heap holds no multi-colour bitmap.
    function useStaticCache() as Boolean {
        return Graphics has :createBufferedBitmap;
    }

    // The colours of the tick ring.
    function getStaticPalette() as Array<ColorType> {
        return [Graphics.COLOR_BLACK, _settings.getAccentColor(), MinimalLayout.COLOR_TICK]
            as Array<ColorType>;
    }

    // The 12-tick ring (a shorter 6 o'clock tick when the bottom field is shown).
    function drawStatic(dc as Dc) as Void {
        MinimalTickRing.draw(dc, _width, _height, _subscreen, _settings.getAccentColor(),
            _settings.getDataField4() != FIELD_NONE);
    }

    // Weather, date, time, seconds, field 1 (hero), fields 2 and 3, and field 4.
    function drawDynamic(dc as Dc, snapshot as SensorSnapshot) as Void {
        if (_settings.isWeatherEnabled()) {
            MinimalIconText.draw(dc, _weatherAt[0], _weatherAt[1],
                FieldFormatter.conditionIcon(snapshot.garminCondition),
                FieldFormatter.formatWeatherTemp(snapshot, _settings.getWeatherUnit()),
                _weatherW);
        }
        _timeBlock.draw(dc, snapshot, _settings, _subscreen);
        MinimalHero.draw(dc, snapshot, _settings, _subscreen);
        _drawStat(dc, snapshot, 0);
        _drawStat(dc, snapshot, 1);
        var field4 = _settings.getDataField4();
        var text = FieldFormatter.getFieldText(field4, snapshot, _settings.getWeatherUnit(),
            _settings.getSecondTimeZoneMinutes());
        if (text != null) {
            MinimalIconText.draw(dc, _field4At[0], _field4At[1],
                FieldFormatter.getFieldIcon(field4, snapshot), text as String, _field4W);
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

    // Fields 1 (hero), 2 and 3 may each show the heart rate (they are settings).
    function getHeartRateClips(dc as Dc) as Array {
        return [MinimalLayout.getHeroClip(dc, _subscreen),
            MinimalLayout.getStatClip(dc, _subscreen, 0),
            MinimalLayout.getStatClip(dc, _subscreen, 1)];
    }

    // Seconds, dc clipped: clear the region, then draw.
    function drawSeconds(dc as Dc, snapshot as SensorSnapshot) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        _timeBlock.drawSeconds(dc, snapshot, _subscreen);
    }

    // Region `index` (0 hero, 1 and 2 the stats) shows the live heart rate only if its
    // field setting says so.
    function isHeartRateShown(index as Number) as Boolean {
        return getField(_settings, index) == FIELD_HEART_RATE;
    }

    // Live heart rate in region `index` (a heart rate region, dc clipped): the hero with
    // its zone bar, or a stat.
    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot, index as Number) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (index == 0) {
            MinimalHero.draw(dc, snapshot, _settings, _subscreen);
        } else {
            _drawStat(dc, snapshot, index - 1);
        }
    }

    // The data field of region 0 (hero, field 1), 1 (field 2) or 2 (field 3).
    // Inputs: settings, region. Output: FIELD_* id.
    static function getField(settings as SettingsManager, index as Number) as Number {
        if (index == 0) { return settings.getDataField1(); }
        if (index == 1) { return settings.getDataField2(); }
        return settings.getDataField3();
    }

    // Field 2 (cell 0, left) or field 3 (cell 1, right): icon + compact value.
    // Inputs: dc, snapshot, cell. Output: none.
    private function _drawStat(dc as Dc, snapshot as SensorSnapshot, cell as Number) as Void {
        var field = getField(_settings, cell + 1);
        var text = FieldFormatter.getCompactText(field, snapshot, _settings.getWeatherUnit(),
            _settings.getSecondTimeZoneMinutes());
        if (text == null) { return; }
        var x = dc.getWidth() / 2 + LayoutUtils.scale(dc,
            (cell == 0) ? -MinimalLayout.STATS_X : MinimalLayout.STATS_X);
        MinimalIconText.draw(dc, x, _statsY, FieldFormatter.getFieldIcon(field, snapshot),
            text as String, _statW);
    }
}
