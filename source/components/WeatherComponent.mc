// Purpose: Stateless renderer for weather data (temp + condition icon).
// CLAUDE.md ref: Section 2.1 — Stateless. Section 4.2 — Never fetches; reads from SensorSnapshot only.
// FREE CONSTRAINT: Weather data sourced from yr.no or Open-Meteo — no paid API, no API key required.

import Toybox.Graphics;
import Toybox.Lang;

class WeatherComponent {

    function initialize() {}

    // Draw weather temperature and condition at top of watch face.
    // If weatherIsValid is false, shows "--°" gracefully.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        if (!snapshot.weatherIsValid) {
            dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx + 40, cy - 40, Graphics.FONT_XTINY, "--°",
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }

        var tempStr  = snapshot.weatherTemp.toString() + "°";
        var condIcon = _conditionIcon(snapshot.weatherCondition);

        dc.setColor(0xCCCCCC, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + 38, cy - 40, Graphics.FONT_XTINY, condIcon,
                    Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + 42, cy - 40, Graphics.FONT_XTINY, tempStr,
                    Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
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
