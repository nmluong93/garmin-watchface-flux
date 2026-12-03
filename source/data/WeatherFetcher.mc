// Purpose: Loads weather data from device storage (pushed by phone via yr.no / Open-Meteo).
// CLAUDE.md ref: Section 4.2 — Weather fetched on sync event only, never polled on a timer.

import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;

class WeatherFetcher {

    // Storage keys — defined as constants, never hardcoded elsewhere.
    // CLAUDE.md Section 5: settings keys as constants in one place only.
    private static const KEY_WEATHER_TEMP      = "wx_temp";
    private static const KEY_WEATHER_CONDITION = "wx_cond";
    private static const KEY_WEATHER_HUMIDITY  = "wx_hum";
    private static const KEY_WEATHER_TIMESTAMP = "wx_ts";

    // 30 minutes in milliseconds — do not fetch more often.
    // CLAUDE.md Section 4.2: MAX_WEATHER_AGE_MS enforced here.
    private const MAX_WEATHER_AGE_MS = 30 * 60 * 1000;

    private var _settings     as SettingsManager;
    private var _sensorCache  as SensorCache?;

    function initialize(settings as SettingsManager) {
        _settings    = settings;
        _sensorCache = null;
    }

    // Inject SensorCache reference after construction (avoids circular dependency).
    function setSensorCache(cache as SensorCache) as Void {
        _sensorCache = cache;
    }

    // Load weather from device Storage. Called by FluxApp.onStorageChanged().
    // CLAUDE.md Section 4.2: this is the ONLY entry point for weather data.
    function loadFromStorage() as Void {
        if (!_settings.isWeatherEnabled()) {
            return;
        }

        try {
            var ts = Application.Storage.getValue(KEY_WEATHER_TIMESTAMP);
            if (ts == null) { return; }

            var age = System.getTimer() - ts;
            if (age > MAX_WEATHER_AGE_MS) {
                // Data too old — mark invalid but keep showing last reading
                _pushToCache(-999, 0, -1, false);
                return;
            }

            var temp = Application.Storage.getValue(KEY_WEATHER_TEMP);
            var cond = Application.Storage.getValue(KEY_WEATHER_CONDITION);
            var hum  = Application.Storage.getValue(KEY_WEATHER_HUMIDITY);

            _pushToCache(
                (temp != null) ? temp : -999,
                (cond != null) ? cond : 0,
                (hum  != null) ? hum  : -1,
                temp != null
            );
        } catch (ex instanceof Lang.Exception) {
            _pushToCache(-999, 0, -1, false);
        }
    }

    // Write weather data into storage (called from phone-side companion app or widget).
    // CLAUDE.md Section 4.2: phone does the HTTP work, watch only reads storage.
    static function storeWeatherData(
        tempCelsius as Number, conditionCode as Number, humidity as Number
    ) as Void {
        try {
            Application.Storage.setValue(KEY_WEATHER_TEMP,      tempCelsius);
            Application.Storage.setValue(KEY_WEATHER_CONDITION, conditionCode);
            Application.Storage.setValue(KEY_WEATHER_HUMIDITY,  humidity);
            Application.Storage.setValue(KEY_WEATHER_TIMESTAMP, System.getTimer());
        } catch (ex instanceof Lang.Exception) {}
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    private function _pushToCache(
        temp as Number, cond as Number, hum as Number, valid as Boolean
    ) as Void {
        if (_sensorCache != null) {
            (_sensorCache as SensorCache).updateWeather(temp, cond, hum, valid);
        }
    }
}
