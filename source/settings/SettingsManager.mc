// Purpose: Single point of access for all user settings. Wraps Application.Properties storage.
// CLAUDE.md ref: Section 2.3 & Section 5 — ONLY place that calls getProperty/setProperty.

import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;

class SettingsManager {

    // -------------------------------------------------------------------------
    // Settings keys — all keys defined here as constants. Never hardcode elsewhere.
    // CLAUDE.md Section 5: settings keys as constants in SettingsManager only.
    // -------------------------------------------------------------------------
    private const KEY_ACCENT_COLOR       = "accentColor";
    private const KEY_SECONDS_ENABLED    = "secondsEnabled";
    private const KEY_WEATHER_ENABLED    = "weatherEnabled";
    private const KEY_WEATHER_UNIT       = "weatherUnit";     // "C" or "F"
    private const KEY_DATA_FIELD_1       = "dataField1";
    private const KEY_DATA_FIELD_2       = "dataField2";
    private const KEY_DATA_FIELD_3       = "dataField3";
    private const KEY_DATA_FIELD_4       = "dataField4";

    // Data field option values — numeric codes matching settings.xml enum
    public static const FIELD_STEPS         = 0;
    public static const FIELD_HEART_RATE    = 1;
    public static const FIELD_CALORIES      = 2;
    public static const FIELD_BATTERY       = 3;
    public static const FIELD_FLOORS        = 4;
    public static const FIELD_ACTIVE_MIN    = 5;
    public static const FIELD_BODY_BATTERY  = 6;
    public static const FIELD_STRESS        = 7;
    public static const FIELD_SPO2          = 8;
    public static const FIELD_NOTIFICATIONS = 9;
    public static const FIELD_SUNRISE       = 10;
    public static const FIELD_SUNSET        = 11;
    public static const FIELD_NONE          = 99;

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

    function initialize() {
        _accentColor    = ACCENT_COLORS[0];
        _secondsEnabled = true;
        _weatherEnabled = true;
        _weatherUnit    = "C";
        _dataField1     = FIELD_STEPS;
        _dataField2     = FIELD_HEART_RATE;
        _dataField3     = FIELD_BATTERY;
        _dataField4     = FIELD_NOTIFICATIONS;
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
            if (unit instanceof String) { _weatherUnit = unit; }

            var f1 = Application.Properties.getValue(KEY_DATA_FIELD_1);
            if (f1 instanceof Number) { _dataField1 = f1; }
            var f2 = Application.Properties.getValue(KEY_DATA_FIELD_2);
            if (f2 instanceof Number) { _dataField2 = f2; }
            var f3 = Application.Properties.getValue(KEY_DATA_FIELD_3);
            if (f3 instanceof Number) { _dataField3 = f3; }
            var f4 = Application.Properties.getValue(KEY_DATA_FIELD_4);
            if (f4 instanceof Number) { _dataField4 = f4; }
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
}
