// Purpose: On-watch settings menu, for when the Connect IQ phone app shows no settings.
// CLAUDE.md ref: Section 2.3 — reads and writes settings only through SettingsManager.

import Toybox.Lang;
import Toybox.WatchUi;

class SettingsMenu extends WatchUi.Menu2 {

    // Inputs: the SettingsManager to read current values from.
    function initialize(settings as SettingsManager) {
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.SettingsTitle) as String});

        addItem(_listItem(settings, SETTING_FIELD_1, Rez.Strings.DataField1Title));
        addItem(_listItem(settings, SETTING_FIELD_2, Rez.Strings.DataField2Title));
        addItem(_listItem(settings, SETTING_FIELD_3, Rez.Strings.DataField3Title));
        addItem(_listItem(settings, SETTING_FIELD_4, Rez.Strings.DataField4Title));
        addItem(_toggleItem(settings, SETTING_WEATHER, Rez.Strings.WeatherTitle));
        addItem(_listItem(settings, SETTING_WEATHER_UNIT, Rez.Strings.WeatherUnitTitle));
        addItem(_toggleItem(settings, SETTING_SECONDS, Rez.Strings.SecondsTitle));
        addItem(_listItem(settings, SETTING_ACCENT_COLOR, Rez.Strings.AccentColorTitle));
    }

    // Values a list setting can take, in menu order. Output: array of stored values.
    static function getOptions(settingId as Number) as Array<Number> {
        if (settingId == SETTING_ACCENT_COLOR) { return [0, 1, 2, 3, 4]; }
        if (settingId == SETTING_WEATHER_UNIT) { return [0, 1]; }
        return [
            FIELD_STEPS, FIELD_DISTANCE, FIELD_CALORIES, FIELD_HEART_RATE,
            FIELD_BODY_BATTERY, FIELD_STRESS, FIELD_BATTERY, FIELD_NOTIFICATIONS,
            FIELD_ACTIVE_MIN, FIELD_FLOORS, FIELD_SPO2, FIELD_SUNRISE, FIELD_SUNSET,
            FIELD_NONE
        ];
    }

    // Display name for one value of a list setting. Inputs: setting id, stored value.
    static function getOptionLabel(settingId as Number, value as Number) as String {
        return WatchUi.loadResource(_optionResource(settingId, value)) as String;
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    private function _listItem(
        settings as SettingsManager, settingId as Number, title as ResourceId
    ) as WatchUi.MenuItem {
        return new WatchUi.MenuItem(
            WatchUi.loadResource(title) as String,
            getOptionLabel(settingId, settings.getSettingValue(settingId)),
            settingId, {});
    }

    private function _toggleItem(
        settings as SettingsManager, settingId as Number, title as ResourceId
    ) as WatchUi.ToggleMenuItem {
        return new WatchUi.ToggleMenuItem(
            WatchUi.loadResource(title) as String, null, settingId,
            settings.getSettingValue(settingId) == 1, {});
    }

    private static function _optionResource(settingId as Number, value as Number) as ResourceId {
        if (settingId == SETTING_ACCENT_COLOR) {
            switch (value) {
                case 1: return Rez.Strings.ColorOrange;
                case 2: return Rez.Strings.ColorGreen;
                case 3: return Rez.Strings.ColorPink;
                case 4: return Rez.Strings.ColorGold;
            }
            return Rez.Strings.ColorBlue;
        }
        if (settingId == SETTING_WEATHER_UNIT) {
            return (value == 1) ? Rez.Strings.Fahrenheit : Rez.Strings.Celsius;
        }
        switch (value) {
            case FIELD_STEPS:         return Rez.Strings.FieldSteps;
            case FIELD_HEART_RATE:    return Rez.Strings.FieldHeartRate;
            case FIELD_CALORIES:      return Rez.Strings.FieldCalories;
            case FIELD_BATTERY:       return Rez.Strings.FieldBattery;
            case FIELD_FLOORS:        return Rez.Strings.FieldFloors;
            case FIELD_ACTIVE_MIN:    return Rez.Strings.FieldActiveMin;
            case FIELD_BODY_BATTERY:  return Rez.Strings.FieldBodyBattery;
            case FIELD_STRESS:        return Rez.Strings.FieldStress;
            case FIELD_SPO2:          return Rez.Strings.FieldSpo2;
            case FIELD_NOTIFICATIONS: return Rez.Strings.FieldNotifications;
            case FIELD_SUNRISE:       return Rez.Strings.FieldSunrise;
            case FIELD_SUNSET:        return Rez.Strings.FieldSunset;
            case FIELD_DISTANCE:      return Rez.Strings.FieldDistance;
        }
        return Rez.Strings.FieldNone;
    }
}
