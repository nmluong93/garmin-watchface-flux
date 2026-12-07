// Purpose: Stateless renderer for weather data (temp + condition icon).
// CLAUDE.md ref: Section 2.1 — Stateless. Section 4.2 — Never fetches; reads from SensorSnapshot only.
// FREE CONSTRAINT: Weather data sourced from yr.no or Open-Meteo — no paid API, no API key required.

import Toybox.Graphics;
import Toybox.Lang;

class WeatherComponent {

    function initialize() {}

    // Draw the temperature at the left of the row above the time, with the current
    // weather condition icon (or a thermometer when the condition is unknown).
    // Inputs: dc, snapshot (temperature is always Celsius), and unit ("C" or "F")
    // from SettingsManager. If weatherIsValid is false, shows "--°C" / "--°F".
    function draw(dc as Dc, snapshot as SensorSnapshot, unit as String) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        // Left of the row just above the time, e.g. "27°C" or "81°F".
        var tempStr = FieldFormatter.formatWeatherTemp(snapshot, unit);
        var y = cy + LayoutUtils.scale(dc, MetricsComponent.ROW_UPPER2);
        MetricsComponent.drawSideItem(dc, cx, y,
            MetricsComponent.SIDE_LEFT, MetricsComponent.COL_UPPER2,
            FieldFormatter.conditionIcon(snapshot.garminCondition), tempStr);
    }
}
