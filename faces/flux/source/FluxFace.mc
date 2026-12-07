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

    // Rajdhani fonts for this screen size (faces/flux/resources-fonts). Burn-in (AMOLED)
    // watches also get the smaller always-on time font: the big time would light more than
    // Garmin's 10% always-on limit (tests/test_battery.py).
    function loadFonts() as Void {
        FontUtils.load(Rez.Fonts.FluxTime, Rez.Fonts.FluxSmall, null);
        if (SleepPolicy.hasBurnInScreen()) {
            FontUtils.loadAod(Rez.Fonts.FluxAod);
        }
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

    // The heart rate field is the one live region.
    function getHeartRateClips(dc as Dc) as Array {
        return [MetricsComponent.getHeartRateClip(dc)];
    }

    // Seconds, dc already clipped.
    function drawSeconds(dc as Dc, snapshot as SensorSnapshot) as Void {
        (_dynamicLayer as DynamicLayer).drawSeconds(dc, snapshot);
    }

    // Live heart rate, dc already clipped to the heart rate field.
    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot, index as Number) as Void {
        (_dynamicLayer as DynamicLayer).drawHeartRate(dc, snapshot);
    }
}
