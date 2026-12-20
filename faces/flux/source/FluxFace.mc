// Purpose: The Flux face: data fields around a Rajdhani time, side gauges and hour ticks.
// CLAUDE.md ref: Section 2.1 — extends BaseFace (shared lifecycle); StaticLayer ticks are
// cached once, DynamicLayer composes stateless components that draw from the SensorSnapshot.

import Toybox.Graphics;
import Toybox.Lang;

class FluxFace extends BaseFace {

    private var _dynamicLayer as DynamicLayer?;

    // Input: the shared settings (read only through its getters).
    function initialize(settings as SettingsManager) {
        BaseFace.initialize(settings);
    }

    // Rajdhani fonts for this screen size (faces/flux/resources-fonts).
    function loadFonts() as Void {
        FontUtils.load(Rez.Fonts.FluxTime, Rez.Fonts.FluxSmall, null);
    }

    // Components allocated once here (CLAUDE.md Section 4.1).
    function layout(dc as Dc) as Void {
        _dynamicLayer = new DynamicLayer(_settings, _subscreen);
    }

    // Accent ticks on black: a 2-colour cache (1 bit per pixel, fits API 3.x heaps and
    // black-and-white Instinct screens).
    function getStaticPalette() as Array<ColorType> {
        return [Graphics.COLOR_BLACK, _settings.getAccentColor()] as Array<ColorType>;
    }

    // The 12 hour ticks (cached by BaseFace).
    function drawStatic(dc as Dc) as Void {
        StaticLayer.draw(dc, _width, _height, _settings.getAccentColor());
    }

    // Time, date, gauges, data fields and weather.
    function drawDynamic(dc as Dc, snapshot as SensorSnapshot) as Void {
        (_dynamicLayer as DynamicLayer).draw(dc, snapshot);
    }

    // CLAUDE.md Section 4.1: always-on is the white time only, shifted by (dx, dy).
    function drawAod(dc as Dc, snapshot as SensorSnapshot, dx as Number, dy as Number)
        as Void {
        (_dynamicLayer as DynamicLayer).drawAod(dc, snapshot, dx, dy);
    }

    // Seconds region next to the time.
    function getSecondsClip(dc as Dc) as [Number, Number, Number, Number]? {
        return TimeComponent.getSecondsClip(dc);
    }

    // The live regions: the left gauge (index 0, field 5) and right gauge (index 1, field 6).
    function getHeartRateClips(dc as Dc) as Array {
        return [MetricsComponent.getHeartRateClip(dc, MetricsComponent.SIDE_LEFT),
            MetricsComponent.getHeartRateClip(dc, MetricsComponent.SIDE_RIGHT)];
    }

    // A gauge is live only while its field is the heart rate, so with neither gauge on
    // heart rate (and seconds off) no per-second update runs. Input: clip index.
    function isHeartRateShown(index as Number) as Boolean {
        return isLiveGauge(index, _settings.getDataField5(), _settings.getDataField6());
    }

    // Whether gauge `index` (0 left, 1 right) shows the live heart rate for the given
    // field 5 and field 6 choices. Inputs: index, field 5, field 6. Output: Boolean.
    static function isLiveGauge(index as Number, field5 as Number, field6 as Number)
        as Boolean {
        return ((index == 0) ? field5 : field6) == FIELD_HEART_RATE;
    }

    // Seconds, dc already clipped.
    function drawSeconds(dc as Dc, snapshot as SensorSnapshot) as Void {
        (_dynamicLayer as DynamicLayer).drawSeconds(dc, snapshot);
    }

    // Live heart rate, dc already clipped to gauge `index` (0 left, 1 right).
    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot, index as Number) as Void {
        var side = (index == 0) ? MetricsComponent.SIDE_LEFT : MetricsComponent.SIDE_RIGHT;
        (_dynamicLayer as DynamicLayer).drawHeartRate(dc, snapshot, side);
    }
}
