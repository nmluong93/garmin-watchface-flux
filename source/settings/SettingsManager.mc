// Purpose: Single point of access for all user settings. Wraps Application.Properties storage.
// CLAUDE.md ref: Section 2.3 & Section 5 — ONLY place that calls getProperty/setProperty.

import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;

// Data field option values — module-level constants so components can reference them
// without needing a SettingsManager instance. Must match settings.xml enum order.
const FIELD_STEPS         = 0;
const FIELD_HEART_RATE    = 1;
const FIELD_CALORIES      = 2;
const FIELD_BATTERY       = 3;
const FIELD_FLOORS        = 4;
const FIELD_ACTIVE_MIN    = 5;
const FIELD_BODY_BATTERY  = 6;
const FIELD_STRESS        = 7;
const FIELD_SPO2          = 8;
const FIELD_NOTIFICATIONS = 9;
const FIELD_SUNRISE       = 10;
const FIELD_SUNSET        = 11;
const FIELD_DISTANCE      = 12;
const FIELD_STEPS_GOAL    = 13;   // % of daily step goal
const FIELD_ACTIVE_DAY    = 14;   // active minutes today
const FIELD_ACTIVE_GOAL   = 15;   // % of weekly active-minutes goal
const FIELD_MOVE_BAR      = 16;   // inactivity move bar level 0-5
const FIELD_RECOVERY      = 17;   // recovery time, hours
const FIELD_RESPIRATION   = 18;   // breaths per minute
const FIELD_RESTING_HR    = 19;
const FIELD_AVG_RESTING_HR = 20;  // 7-day average resting heart rate
const FIELD_HR_MIN        = 21;   // lowest heart rate, last 4 hours
const FIELD_HR_MAX        = 22;   // highest heart rate, last 4 hours
const FIELD_VO2MAX        = 23;
const FIELD_BATTERY_DAYS  = 24;
const FIELD_PHONE         = 25;   // phone connected on/off
const FIELD_ALARMS        = 26;
const FIELD_DND           = 27;   // do not disturb on/off
const FIELD_FEELS_LIKE    = 28;
const FIELD_HIGH_LOW      = 29;   // today's high / low temperature
const FIELD_RAIN_CHANCE   = 30;
const FIELD_HUMIDITY      = 31;
const FIELD_WIND          = 32;
const FIELD_CONDITION     = 33;   // weather condition icon + name
const FIELD_SECOND_TIME   = 34;   // second time zone
const FIELD_WEEK_NUMBER   = 35;
const FIELD_MOON          = 36;
const FIELD_DAY_OF_YEAR   = 37;
const FIELD_SUN_NEXT      = 38;   // time until next sunrise or sunset
const FIELD_CITY          = 39;   // weather location name
const FIELD_NONE          = 99;

class SettingsManager {

    // -------------------------------------------------------------------------
    // Settings keys — all keys defined here as constants. Never hardcode elsewhere.
    // CLAUDE.md Section 5: settings keys as constants in SettingsManager only.
    // -------------------------------------------------------------------------
    private const KEY_ACCENT_COLOR       = "accentColor";
    private const KEY_SECONDS_ENABLED    = "secondsEnabled";
    private const KEY_WEATHER_ENABLED    = "weatherEnabled";
    private const KEY_WEATHER_UNIT       = "weatherUnit";     // stored as 0 = C, 1 = F (list settings must be numeric)
    private const KEY_DATA_FIELD_1       = "fieldTopLeft";
    private const KEY_DATA_FIELD_2       = "fieldTopRight";
    private const KEY_DATA_FIELD_3       = "fieldRight";
    private const KEY_DATA_FIELD_4       = "fieldBottom";
    private const KEY_DATA_FIELD_5       = "fieldGaugeLeft";
    private const KEY_DATA_FIELD_6       = "fieldGaugeRight";
    private const KEY_SECOND_TZ          = "secondTimeZone";  // hours from UTC, e.g. 7 or 5.5

    // Preset accent colors
    private const ACCENT_COLORS = [
        0x00BFFF,  // 0: Electric Blue (default)
        0xFF4500,  // 1: Blaze Orange
        0x00FF7F,  // 2: Spring Green
        0xFF1493,  // 3: Deep Pink
        0xFFD700,  // 4: Gold
    ];

    // Cached values — reloaded in reload()
    private var _accentColor     as Number;
    private var _secondsEnabled  as Boolean;
    private var _weatherEnabled  as Boolean;
    private var _weatherUnit     as String;
    private var _dataField1      as Number;
    private var _dataField2      as Number;
    private var _dataField3      as Number;
    private var _dataField4      as Number;
    private var _dataField5      as Number;
    private var _dataField6      as Number;
    private var _secondTzMinutes as Number;

    function initialize() {
        _accentColor    = ACCENT_COLORS[0];
        _secondsEnabled = true;
        _weatherEnabled = true;
        _weatherUnit    = "C";
        _dataField1     = FIELD_RAIN_CHANCE;
        _dataField2     = FIELD_HUMIDITY;
        _dataField3     = FIELD_STEPS;
        _dataField4     = FIELD_CITY;
        _dataField5     = FIELD_HEART_RATE;
        _dataField6     = FIELD_BODY_BATTERY;
        _secondTzMinutes = 0;
        reload();
    }

    // Load all settings from storage. Called on init and on settings change.
    function reload() as Void {
        try {
            var colorIdx = Application.Properties.getValue(KEY_ACCENT_COLOR);
            if (colorIdx instanceof Number && colorIdx >= 0 && colorIdx < ACCENT_COLORS.size()) {
                _accentColor = ACCENT_COLORS[colorIdx];
            }

            var sec = Application.Properties.getValue(KEY_SECONDS_ENABLED);
            if (sec instanceof Boolean) { _secondsEnabled = sec; }

            var wx = Application.Properties.getValue(KEY_WEATHER_ENABLED);
            if (wx instanceof Boolean) { _weatherEnabled = wx; }

            var unit = Application.Properties.getValue(KEY_WEATHER_UNIT);
            if (unit instanceof Number) { _weatherUnit = (unit == 1) ? "F" : "C"; }

            var f1 = Application.Properties.getValue(KEY_DATA_FIELD_1);
            if (f1 instanceof Number) { _dataField1 = f1; }
            var f2 = Application.Properties.getValue(KEY_DATA_FIELD_2);
            if (f2 instanceof Number) { _dataField2 = f2; }
            var f3 = Application.Properties.getValue(KEY_DATA_FIELD_3);
            if (f3 instanceof Number) { _dataField3 = f3; }
            var f4 = Application.Properties.getValue(KEY_DATA_FIELD_4);
            if (f4 instanceof Number) { _dataField4 = f4; }
            var f5 = Application.Properties.getValue(KEY_DATA_FIELD_5);
            if (f5 instanceof Number) { _dataField5 = f5; }
            var f6 = Application.Properties.getValue(KEY_DATA_FIELD_6);
            if (f6 instanceof Number) { _dataField6 = f6; }
            var tz = Application.Properties.getValue(KEY_SECOND_TZ);
            if (tz instanceof Float || tz instanceof Number) {
                _secondTzMinutes = (tz.toFloat() * 60.0f).toNumber();
            }
        } catch (ex instanceof Lang.Exception) {
            // Keep defaults on any storage error
        }
    }

    // -------------------------------------------------------------------------
    // Getters — CLAUDE.md Section 3.3: boolean getters use is*/has* prefix
    // -------------------------------------------------------------------------

    function getAccentColor()    as Number  { return _accentColor;    }
    function isSecondsEnabled()  as Boolean { return _secondsEnabled; }
    function isWeatherEnabled()  as Boolean { return _weatherEnabled; }
    function getWeatherUnit()    as String  { return _weatherUnit;    }
    function getDataField1()     as Number  { return _dataField1;     }
    function getDataField2()     as Number  { return _dataField2;     }
    function getDataField3()     as Number  { return _dataField3;     }
    function getDataField4()     as Number  { return _dataField4;     }
    // Fields 5 and 6: the left and right side gauges of faces that have them (Flux).
    function getDataField5()     as Number  { return _dataField5;     }
    function getDataField6()     as Number  { return _dataField6;     }
    // Second time zone as minutes from UTC (e.g. 420 for UTC+7).
    function getSecondTimeZoneMinutes() as Number { return _secondTzMinutes; }
}
