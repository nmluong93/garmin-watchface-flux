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
        var temp = snapshot.weatherTemp;
        if (unit.equals("F")) {
            temp = (temp * 9 + 160) / 5;   // integer C -> F: C * 9/5 + 32
        }
        var tempStr = snapshot.weatherIsValid
            ? temp.toString() + "°" + unit : "--°" + unit;
        var y = cy + LayoutUtils.scale(dc, MetricsComponent.ROW_UPPER2);
        MetricsComponent.drawSideItem(dc, cx, y,
            MetricsComponent.SIDE_LEFT,
            MetricsComponent.conditionIcon(snapshot.garminCondition), tempStr);
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    // Map Open-Meteo WMO condition codes to simple ASCII icons.
    // Using numeric codes since not all Garmin Weather.CONDITION_* constants
    // exist on all devices. No external icon assets needed — ASCII only.
    // FREE CONSTRAINT: No paid icon library or CDN — ASCII only.
    // Open-Meteo WMO codes: 0=clear, 1-3=partly cloudy, 45/48=fog,
    // 51-55=drizzle, 61-67=rain, 71-77=snow, 80-82=showers, 95-99=thunderstorm
    private function _conditionIcon(condition as Number) as String {
        if (condition == 0) {
            return "Sun";
        } else if (condition <= 3) {
            return "Cld";
        } else if (condition == 45 || condition == 48) {
            return "Fog";
        } else if (condition >= 51 && condition <= 55) {
            return "Dri";
        } else if (condition >= 61 && condition <= 67) {
            return "Rn";
        } else if (condition >= 71 && condition <= 77) {
            return "Sno";
        } else if (condition >= 80 && condition <= 82) {
            return "Shwr";
        } else if (condition >= 95) {
            return "Thr";
        }
        return "~";
    }
}
