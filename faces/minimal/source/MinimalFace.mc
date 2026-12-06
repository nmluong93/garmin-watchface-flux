// Purpose: The Minimal face: accent date, big time, a stats pill (fields 1 | 2 | 3) with
// captions, weather and field 4, inside a 60-tick ring with accent ticks on the right.
// CLAUDE.md ref: Section 2.1 — extends BaseFace (shared lifecycle); the tick ring is the
// cached static art, the rest is drawn from the SensorSnapshot by stateless renderers.

import Toybox.Graphics;
import Toybox.Lang;

class MinimalFace extends BaseFace {

    private var _timeBlock as MinimalTimeBlock;
    private var _statsPill as MinimalStatsPill;
    private var _weatherAt as [Number, Number] = [0, 0];
    private var _field4Y   as Number = 0;
    private var _weatherW  as Number = 0;
    private var _field4W   as Number = 0;

    // Input: the shared settings (read only through its getters).
    function initialize(settings as SettingsManager) {
        BaseFace.initialize(settings);
        _timeBlock = new MinimalTimeBlock();
        _statsPill = new MinimalStatsPill();
    }

    // Rajdhani fonts (same family as Flux) for this screen size (faces/minimal/resources-fonts).
    function loadFonts() as Void {
        FontUtils.load(Rez.Fonts.MinimalTime, Rez.Fonts.MinimalSmall, Rez.Fonts.MinimalLabel);
    }

    // Positions that depend only on the screen, computed once.
    function layout(dc as Dc) as Void {
        _weatherAt = MinimalLayout.getWeatherCenter(dc, _subscreen);
        _field4Y   = MinimalLayout.rowY(dc, MinimalLayout.ROW_FIELD4, _subscreen);
        _weatherW  = MinimalLayout.getItemMaxWidth(dc, _weatherAt[1]);
        _field4W   = MinimalLayout.getItemMaxWidth(dc, _field4Y);
    }

    // Cache the ring in the graphics pool (API 4+). On API 3.x watches the 60 lines are
    // drawn directly once a minute, so the small app heap holds no multi-colour bitmap.
    function useStaticCache() as Boolean {
        return Graphics has :createBufferedBitmap;
    }

    // The colours of the tick ring.
    function getStaticPalette() as Array<ColorType> {
        return [Graphics.COLOR_BLACK, Graphics.COLOR_WHITE, _settings.getAccentColor(),
            MinimalLayout.COLOR_TICK, MinimalLayout.COLOR_TICK_DIM] as Array<ColorType>;
    }

    // The 60-tick ring (a shorter 6 o'clock tick when the bottom field is shown).
    function drawStatic(dc as Dc) as Void {
        MinimalTickRing.draw(dc, _width, _height, _subscreen, _settings.getAccentColor(),
            _settings.getDataField4() != FIELD_NONE);
    }

    // Weather, date, time, seconds, the stats pill and field 4.
    function drawDynamic(dc as Dc, snapshot as SensorSnapshot) as Void {
        if (_settings.isWeatherEnabled()) {
            MinimalIconText.draw(dc, _weatherAt[0], _weatherAt[1],
                FieldFormatter.conditionIcon(snapshot.garminCondition),
                FieldFormatter.formatWeatherTemp(snapshot, _settings.getWeatherUnit()),
                _weatherW);
        }
        _timeBlock.draw(dc, snapshot, _settings, _subscreen);
        _statsPill.draw(dc, snapshot, _settings, _subscreen);
        var field4 = _settings.getDataField4();
        var text = FieldFormatter.getFieldText(field4, snapshot, _settings.getWeatherUnit(),
            _settings.getSecondTimeZoneMinutes());
        if (text != null) {
            MinimalIconText.draw(dc, dc.getWidth() / 2, _field4Y,
                FieldFormatter.getFieldIcon(field4, snapshot), text as String, _field4W);
        }
    }

    // CLAUDE.md Section 4.1: always-on is the white time only, shifted by (dx, dy).
    function drawAod(dc as Dc, snapshot as SensorSnapshot, dx as Number, dy as Number)
        as Void {
        _timeBlock.drawTime(dc, snapshot, _subscreen, dx, dy);
    }

    // Seconds digits right of the time.
    function getSecondsClip(dc as Dc) as [Number, Number, Number, Number]? {
        return MinimalLayout.getSecondsClip(dc, _subscreen);
    }

    // Every pill cell may show the heart rate (fields 1-3 are settings).
    function getHeartRateClips(dc as Dc) as Array {
        return [MinimalLayout.getCellClip(dc, _subscreen, 0),
            MinimalLayout.getCellClip(dc, _subscreen, 1),
            MinimalLayout.getCellClip(dc, _subscreen, 2)];
    }

    // Seconds, dc clipped: clear the region, then draw.
    function drawSeconds(dc as Dc, snapshot as SensorSnapshot) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        _timeBlock.drawSeconds(dc, snapshot, _subscreen);
    }

    // Pill cell `index` shows the live heart rate only if the setting says so.
    function isHeartRateShown(index as Number) as Boolean {
        return MinimalStatsPill.getField(_settings, index) == FIELD_HEART_RATE;
    }

    // Live heart rate in pill cell `index` (a heart rate cell, dc clipped).
    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot, index as Number) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        _statsPill.drawCell(dc, snapshot, _settings, _subscreen, index);
    }
}
