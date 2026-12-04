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
const FIELD_NONE          = 99;

// Setting ids used by the on-watch settings menu (SettingsMenu) to read/write one setting
// without knowing its storage key.
const SETTING_ACCENT_COLOR = 0;
const SETTING_SECONDS      = 1;
const SETTING_WEATHER      = 2;
const SETTING_WEATHER_UNIT = 3;
const SETTING_FIELD_1      = 4;
const SETTING_FIELD_2      = 5;
const SETTING_FIELD_3      = 6;
const SETTING_FIELD_4      = 7;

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
    private var _accentIndex     as Number;
    private var _secondsEnabled  as Boolean;
    private var _weatherEnabled  as Boolean;
    private var _weatherUnit     as String;
    private var _dataField1      as Number;
    private var _dataField2      as Number;
    private var _dataField3      as Number;
    private var _dataField4      as Number;

    function initialize() {
        _accentColor    = ACCENT_COLORS[0];
        _accentIndex    = 0;
        _secondsEnabled = true;
        _weatherEnabled = true;
        _weatherUnit    = "C";
        _dataField1     = FIELD_DISTANCE;
        _dataField2     = FIELD_CALORIES;
        _dataField3     = FIELD_NOTIFICATIONS;
        _dataField4     = FIELD_STEPS;
        reload();
    }

    // Load all settings from storage. Called on init and on settings change.
    function reload() as Void {
        try {
            var colorIdx = Application.Properties.getValue(KEY_ACCENT_COLOR);
            if (colorIdx instanceof Number && colorIdx >= 0 && colorIdx < ACCENT_COLORS.size()) {
                _accentColor = ACCENT_COLORS[colorIdx];
                _accentIndex = colorIdx;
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

    // -------------------------------------------------------------------------
    // On-watch settings menu access. A sideloaded watch face has no settings page in
    // the Connect IQ phone app, so the watch menu writes settings through here.
    // -------------------------------------------------------------------------

    // Current stored value of a SETTING_* id: a list index / field id, or 1/0 for on/off.
    function getSettingValue(settingId as Number) as Number {
        switch (settingId) {
            case SETTING_ACCENT_COLOR: return _accentIndex;
            case SETTING_SECONDS:      return _secondsEnabled ? 1 : 0;
            case SETTING_WEATHER:      return _weatherEnabled ? 1 : 0;
            case SETTING_WEATHER_UNIT: return _weatherUnit.equals("F") ? 1 : 0;
            case SETTING_FIELD_1:      return _dataField1;
            case SETTING_FIELD_2:      return _dataField2;
            case SETTING_FIELD_3:      return _dataField3;
            case SETTING_FIELD_4:      return _dataField4;
        }
        return 0;
    }

    // Save a SETTING_* id to persistent storage and reload the cached values.
    // Inputs: setting id and its new value (as returned by getSettingValue). Output: none.
    function setSettingValue(settingId as Number, value as Number) as Void {
        try {
            switch (settingId) {
                case SETTING_ACCENT_COLOR:
                    Application.Properties.setValue(KEY_ACCENT_COLOR, value);
                    break;
                case SETTING_SECONDS:
                    Application.Properties.setValue(KEY_SECONDS_ENABLED, value == 1);
                    break;
                case SETTING_WEATHER:
                    Application.Properties.setValue(KEY_WEATHER_ENABLED, value == 1);
                    break;
                case SETTING_WEATHER_UNIT:
                    Application.Properties.setValue(KEY_WEATHER_UNIT, value);
                    break;
                case SETTING_FIELD_1:
                    Application.Properties.setValue(KEY_DATA_FIELD_1, value);
                    break;
                case SETTING_FIELD_2:
                    Application.Properties.setValue(KEY_DATA_FIELD_2, value);
                    break;
                case SETTING_FIELD_3:
                    Application.Properties.setValue(KEY_DATA_FIELD_3, value);
                    break;
                case SETTING_FIELD_4:
                    Application.Properties.setValue(KEY_DATA_FIELD_4, value);
                    break;
            }
        } catch (ex instanceof Lang.Exception) {
            // Storage write failed: keep the previous value
        }
        reload();
    }
}
