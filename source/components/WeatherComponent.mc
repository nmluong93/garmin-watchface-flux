// Purpose: Stateless renderer for weather data (temp + condition icon).
// CLAUDE.md ref: Section 2.1 — Stateless. Section 4.2 — Never fetches; reads from SensorSnapshot only.
// FREE CONSTRAINT: Weather data sourced from yr.no or Open-Meteo — no paid API, no API key required.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Weather;

class WeatherComponent {

    function initialize() {}

    // Draw weather temperature and condition at top of watch face.
    // If weatherIsValid is false, shows "--°" gracefully.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        if (!snapshot.weatherIsValid) {
            dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, cy - 65, Graphics.FONT_TINY, "--°", Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }

        var tempStr  = snapshot.weatherTemp.toString() + "°";
        var condIcon = _conditionIcon(snapshot.weatherCondition);

        dc.setColor(0xCCCCCC, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - 15, cy - 65, Graphics.FONT_TINY, condIcon, Graphics.TEXT_JUSTIFY_RIGHT);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - 10, cy - 65, Graphics.FONT_TINY, tempStr, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    // Map Garmin Weather condition codes to simple ASCII icons.
    // No external icon assets needed — pure text, zero memory cost.
    // FREE CONSTRAINT: No paid icon library or CDN — ASCII only.
    private function _conditionIcon(condition as Number) as String {
        switch (condition) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_FAIR:
                return "☀";
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_MOSTLY_CLOUDY:
                return "⛅";
            case Weather.CONDITION_CLOUDY:
            case Weather.CONDITION_OVERCAST:
                return "☁";
            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_SHOWERS:
                return "🌧";
            case Weather.CONDITION_THUNDERSTORM:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
                return "⛈";
            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
                return "❄";
            case Weather.CONDITION_WIND:
            case Weather.CONDITION_WINDY:
                return "💨";
            case Weather.CONDITION_FOG:
            case Weather.CONDITION_HAZY:
                return "🌫";
            default:
                return "~";
        }
    }
}
