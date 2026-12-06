// Purpose: Shared text and icon for every data field (steps, heart rate, weather, ...).
// CLAUDE.md ref: Section 2.1/5 — stateless formatting of SensorSnapshot values, shared by
// every face so a field reads the same everywhere. No drawing, no Garmin API calls.

import Toybox.Lang;

class FieldFormatter {

    // Longest weather place name shown, in characters (text before the first comma).
    public static const CITY_MAX_CHARS = 10;

    // Compact value text for a field. Inputs: field id (FIELD_*), snapshot, temperature
    // unit ("C" or "F") and the second time zone in minutes from UTC.
    // Output: the text, "--" when the data isn't available, or null for FIELD_NONE.
    // Public and static so the simulator test can check every field on the device.
    static function getFieldText(
        fieldId as Number, snapshot as SensorSnapshot, unit as String, tzMinutes as Number
    ) as String? {
        switch (fieldId) {
            case FIELD_STEPS:         return snapshot.steps.toString();
            case FIELD_DISTANCE:      return (snapshot.distanceCm / 100000.0f).format("%.1f");
            case FIELD_HEART_RATE:    return _orDash(snapshot.heartRate, "");
            case FIELD_CALORIES:      return snapshot.calories.toString();
            case FIELD_BATTERY:       return snapshot.batteryPercent.toString();
            case FIELD_FLOORS:        return snapshot.floorsClimbed.toString();
            case FIELD_ACTIVE_MIN:    return snapshot.activeMinutes.toString();
            case FIELD_BODY_BATTERY:  return _orDash(snapshot.bodyBattery, "");
            case FIELD_STRESS:        return _orDash(snapshot.stress, "");
            case FIELD_SPO2:          return _orDash(snapshot.spo2, "%");
            case FIELD_NOTIFICATIONS: return snapshot.notificationCount.toString();
            case FIELD_SUNRISE:       return _formatMinutes(snapshot.sunriseMinutes);
            case FIELD_SUNSET:        return _formatMinutes(snapshot.sunsetMinutes);
            case FIELD_STEPS_GOAL:
                return _percent(snapshot.steps, snapshot.stepsGoal);
            case FIELD_ACTIVE_DAY:    return snapshot.activeMinutesDay.toString();
            case FIELD_ACTIVE_GOAL:
                return _percent(snapshot.activeMinutes, snapshot.activeMinutesWeekGoal);
            case FIELD_MOVE_BAR:      return _orDash(snapshot.moveBarLevel, "");
            case FIELD_RECOVERY:      return _orDash(snapshot.recoveryHours, "h");
            case FIELD_RESPIRATION:   return _orDash(snapshot.respirationRate, "");
            case FIELD_RESTING_HR:    return _orDash(snapshot.restingHeartRate, "");
            case FIELD_AVG_RESTING_HR: return _orDash(snapshot.avgRestingHeartRate, "");
            case FIELD_HR_MIN:        return _orDash(snapshot.heartRateMin, "");
            case FIELD_HR_MAX:        return _orDash(snapshot.heartRateMax, "");
            case FIELD_VO2MAX:        return _orDash(snapshot.vo2max, "");
            case FIELD_BATTERY_DAYS:
                return (snapshot.batteryDays > 0.0f)
                    ? snapshot.batteryDays.toNumber().toString() + "d" : "--";
            case FIELD_PHONE:         return snapshot.phoneConnected ? "On" : "Off";
            case FIELD_ALARMS:        return snapshot.alarmCount.toString();
            case FIELD_DND:           return snapshot.doNotDisturb ? "On" : "Off";
            case FIELD_FEELS_LIKE:    return _temperature(snapshot.feelsLike, unit);
            case FIELD_HIGH_LOW:
                if (snapshot.tempHigh == -999 || snapshot.tempLow == -999) { return "--/--"; }
                return _degrees(snapshot.tempHigh, unit) + "/" + _degrees(snapshot.tempLow, unit);
            case FIELD_RAIN_CHANCE:   return _orDash(snapshot.rainChance, "%");
            case FIELD_HUMIDITY:      return _orDash(snapshot.weatherHumidity, "%");
            case FIELD_WIND:          return _wind(snapshot, unit);
            case FIELD_CONDITION:     return conditionName(snapshot.garminCondition);
            case FIELD_SECOND_TIME:
                return _formatMinutes(((snapshot.utcMinutes + tzMinutes) % 1440 + 1440) % 1440);
            case FIELD_WEEK_NUMBER:   return "W" + snapshot.weekNumber.toString();
            case FIELD_MOON:          return _moonName(snapshot.moonPhase);
            case FIELD_DAY_OF_YEAR:   return "D" + snapshot.dayOfYear.toString();
            case FIELD_SUN_NEXT:      return _sunCountdown(snapshot);
            case FIELD_CITY:          return _city(snapshot.locationName);
        }
        return null;
    }

    // Icon id (DrawUtils.ICON_*) for a field. Inputs: field id and snapshot (the weather
    // condition and moon phase pick their icon from the data).
    static function getFieldIcon(fieldId as Number, snapshot as SensorSnapshot) as Number {
        switch (fieldId) {
            case FIELD_STEPS:         return DrawUtils.ICON_STEPS;
            case FIELD_STEPS_GOAL:    return DrawUtils.ICON_STEPS;
            case FIELD_DISTANCE:      return DrawUtils.ICON_DISTANCE;
            case FIELD_HEART_RATE:    return DrawUtils.ICON_HEART;
            case FIELD_RESTING_HR:    return DrawUtils.ICON_HEART;
            case FIELD_AVG_RESTING_HR: return DrawUtils.ICON_HEART;
            case FIELD_HR_MIN:        return DrawUtils.ICON_HEART;
            case FIELD_HR_MAX:        return DrawUtils.ICON_HEART;
            case FIELD_CALORIES:      return DrawUtils.ICON_FLAME;
            case FIELD_BATTERY:       return DrawUtils.ICON_BATTERY;
            case FIELD_BATTERY_DAYS:  return DrawUtils.ICON_BATTERY;
            case FIELD_BODY_BATTERY:  return DrawUtils.ICON_BOLT;
            case FIELD_NOTIFICATIONS: return DrawUtils.ICON_MAIL;
            case FIELD_SUNRISE:       return DrawUtils.ICON_SUN;
            case FIELD_SUNSET:        return DrawUtils.ICON_SUN;
            case FIELD_SUN_NEXT:      return DrawUtils.ICON_SUN;
            case FIELD_FLOORS:        return DrawUtils.ICON_STAIRS;
            case FIELD_ACTIVE_MIN:    return DrawUtils.ICON_TIMER;
            case FIELD_ACTIVE_DAY:    return DrawUtils.ICON_TIMER;
            case FIELD_ACTIVE_GOAL:   return DrawUtils.ICON_TIMER;
            case FIELD_RECOVERY:      return DrawUtils.ICON_TIMER;
            case FIELD_MOVE_BAR:      return DrawUtils.ICON_STEPS;
            case FIELD_STRESS:        return DrawUtils.ICON_STRESS;
            case FIELD_RESPIRATION:   return DrawUtils.ICON_WIND;
            case FIELD_VO2MAX:        return DrawUtils.ICON_HEART;
            case FIELD_SPO2:          return DrawUtils.ICON_DROP;
            case FIELD_HUMIDITY:      return DrawUtils.ICON_DROP;
            case FIELD_RAIN_CHANCE:   return DrawUtils.ICON_RAIN;
            case FIELD_FEELS_LIKE:    return DrawUtils.ICON_THERMO;
            case FIELD_HIGH_LOW:      return DrawUtils.ICON_THERMO;
            case FIELD_WIND:          return DrawUtils.ICON_WIND;
            case FIELD_CONDITION:     return conditionIcon(snapshot.garminCondition);
            case FIELD_PHONE:         return DrawUtils.ICON_PHONE;
            case FIELD_ALARMS:        return DrawUtils.ICON_BELL;
            case FIELD_DND:           return DrawUtils.ICON_MOON;
            case FIELD_MOON:          return DrawUtils.ICON_MOON;
            case FIELD_SECOND_TIME:   return DrawUtils.ICON_GLOBE;
            case FIELD_WEEK_NUMBER:   return DrawUtils.ICON_CALENDAR;
            case FIELD_DAY_OF_YEAR:   return DrawUtils.ICON_CALENDAR;
            case FIELD_CITY:          return DrawUtils.ICON_DISTANCE;
        }
        return DrawUtils.ICON_NONE;
    }

    // Weather icon (DrawUtils.ICON_*) for a Garmin Weather.CONDITION_* code; the
    // thermometer when the condition is unknown.
    static function conditionIcon(code as Number) as Number {
        switch (_conditionGroup(code)) {
            case 0: return DrawUtils.ICON_SUN;
            case 1: return DrawUtils.ICON_PARTLY;
            case 2: return DrawUtils.ICON_CLOUD;
            case 3: return DrawUtils.ICON_RAIN;
            case 4: return DrawUtils.ICON_STORM;
            case 5: return DrawUtils.ICON_SNOW;
            case 6: return DrawUtils.ICON_FOG;
            case 7: return DrawUtils.ICON_WIND;
        }
        return DrawUtils.ICON_THERMO;
    }

    // Short weather name for a Garmin Weather.CONDITION_* code, "--" if unknown.
    static function conditionName(code as Number) as String {
        switch (_conditionGroup(code)) {
            case 0: return "Clear";
            case 1: return "P.Cloud";
            case 2: return "Cloudy";
            case 3: return "Rain";
            case 4: return "Storm";
            case 5: return "Snow";
            case 6: return "Fog";
            case 7: return "Windy";
        }
        return "--";
    }

    // Garmin condition code -> group: 0 clear, 1 partly cloudy, 2 cloudy, 3 rain,
    // 4 thunder, 5 snow/ice, 6 fog/haze/dust, 7 wind; -1 unknown.
    private static function _conditionGroup(code as Number) as Number {
        if (code == 0 || code == 22 || code == 23 || code == 40) { return 0; }
        if (code == 1 || code == 52) { return 1; }
        if (code == 2 || code == 20) { return 2; }
        if (code == 3 || code == 11 || code == 13 || code == 14 || code == 15
                || (code >= 24 && code <= 27) || code == 31 || code == 45) { return 3; }
        if (code == 6 || code == 12 || code == 28 || code == 32 || code == 36
                || code == 41 || code == 42) { return 4; }
        if (code == 4 || code == 7 || code == 10 || (code >= 16 && code <= 19)
                || code == 21 || code == 34 || code == 43 || code == 44
                || (code >= 46 && code <= 51)) { return 5; }
        if (code == 8 || code == 9 || code == 29 || code == 30 || code == 33 || code == 35
                || (code >= 37 && code <= 39)) { return 6; }
        if (code == 5) { return 7; }
        return -1;
    }

    private static function _orDash(value as Number, suffix as String) as String {
        return (value >= 0) ? value.toString() + suffix : "--";
    }

    private static function _percent(value as Number, goal as Number) as String {
        if (goal <= 0) { return "--"; }
        return (value * 100 / goal).toString() + "%";
    }

    // Celsius input; "F" converts. Output like "27" (no unit), used for high/low.
    private static function _degrees(celsius as Number, unit as String) as String {
        var t = unit.equals("F") ? (celsius * 9 + 160) / 5 : celsius;
        return t.toString();
    }

    private static function _temperature(celsius as Number, unit as String) as String {
        if (celsius == -999) { return "--°"; }
        return _degrees(celsius, unit) + "°";
    }

    // Wind speed (km/h, or mph with °F) and the compass direction it comes from.
    private static function _wind(snapshot as SensorSnapshot, unit as String) as String {
        if (snapshot.windSpeedKmh < 0) { return "--"; }
        var speed = unit.equals("F") ? snapshot.windSpeedKmh * 5 / 8 : snapshot.windSpeedKmh;
        if (snapshot.windBearing < 0) { return speed.toString(); }
        var dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
        return speed.toString() + dirs[((snapshot.windBearing + 22) % 360) / 45];
    }

    private static function _moonName(phase as Number) as String {
        var names = ["New", "Wax C", "1st Q", "Wax G", "Full", "Wan G", "3rd Q", "Wan C"];
        return names[MathUtils.clamp(phase, 0, 7)];
    }

    // Time until the next sunrise or sunset, e.g. "2h15", or "--" without a position.
    private static function _sunCountdown(snapshot as SensorSnapshot) as String {
        if (snapshot.sunriseMinutes < 0 || snapshot.sunsetMinutes < 0) { return "--"; }
        var now = snapshot.hour * 60 + snapshot.minute;
        var target = snapshot.sunriseMinutes;
        if (now >= snapshot.sunriseMinutes && now < snapshot.sunsetMinutes) {
            target = snapshot.sunsetMinutes;
        }
        var left = ((target - now) % 1440 + 1440) % 1440;
        return (left / 60).toString() + "h" + (left % 60).format("%02d");
    }

    // Weather place name, trimmed to fit a side slot: text before the first comma,
    // at most CITY_MAX_CHARS characters.
    private static function _city(name as String) as String {
        if (name.length() == 0) { return "--"; }
        var comma = name.find(",");
        var city = (comma != null) ? name.substring(0, comma) : name;
        if (city.length() > CITY_MAX_CHARS) { city = city.substring(0, CITY_MAX_CHARS); }
        return city;
    }

    private static function _formatMinutes(totalMin as Number) as String {
        if (totalMin < 0) { return "--:--"; }
        var h = totalMin / 60;
        var m = totalMin % 60;
        return h.format("%02d") + ":" + m.format("%02d");
    }

    // Short number for tight slots: 950 -> "950", 6890 -> "6.8k" (rounded down, so 9999
    // stays "9.9k"), 12345 -> "12k". Input: a non-negative count (steps, calories).
    // Output: at most 4 characters below a million.
    static function formatCompact(value as Number) as String {
        if (value < 1000) { return value.toString(); }
        if (value < 10000) {
            return (value / 1000).toString() + "." + ((value % 1000) / 100).toString() + "k";
        }
        if (value < 1000000) { return (value / 1000).toString() + "k"; }
        return (value / 1000000).toString() + "M";
    }

    // Battery as "72%". Input: percent 0..100. Output: text.
    static function formatPercent(value as Number) as String {
        return value.toString() + "%";
    }

    // Current temperature with unit, "27°C" / "81°F", or "--°C" when there is no weather.
    // Inputs: snapshot (Celsius) and unit ("C" or "F"). Output: text.
    static function formatWeatherTemp(snapshot as SensorSnapshot, unit as String) as String {
        if (!snapshot.weatherIsValid) { return "--°" + unit; }
        var temp = snapshot.weatherTemp;
        if (unit.equals("F")) {
            temp = (temp * 9 + 160) / 5;   // integer C -> F: C * 9/5 + 32
        }
        return temp.toString() + "°" + unit;
    }

    // Value text for narrow slots: like getFieldText, but counts are compact ("6.8k")
    // and battery carries its "%". Inputs and output as getFieldText.
    static function getCompactText(
        fieldId as Number, snapshot as SensorSnapshot, unit as String, tzMinutes as Number
    ) as String? {
        switch (fieldId) {
            case FIELD_STEPS:    return formatCompact(snapshot.steps);
            case FIELD_CALORIES: return formatCompact(snapshot.calories);
            case FIELD_BATTERY:  return formatPercent(snapshot.batteryPercent);
        }
        return getFieldText(fieldId, snapshot, unit, tzMinutes);
    }

    // Short upper-case caption of a field ("HR", "STEPS", "BATT"), "" for FIELD_NONE.
    // Only A-Z, 0-9 and spaces. Input: field id. Output: caption.
    static function getFieldLabel(fieldId as Number) as String {
        switch (fieldId) {
            case FIELD_STEPS:         return "STEPS";
            case FIELD_STEPS_GOAL:    return "GOAL";
            case FIELD_DISTANCE:      return "KM";
            case FIELD_HEART_RATE:    return "HR";
            case FIELD_RESTING_HR:    return "REST HR";
            case FIELD_AVG_RESTING_HR: return "AVG HR";
            case FIELD_HR_MIN:        return "MIN HR";
            case FIELD_HR_MAX:        return "MAX HR";
            case FIELD_CALORIES:      return "KCAL";
            case FIELD_BATTERY:       return "BATT";
            case FIELD_BATTERY_DAYS:  return "DAYS";
            case FIELD_BODY_BATTERY:  return "BODY";
            case FIELD_NOTIFICATIONS: return "MSGS";
            case FIELD_SUNRISE:       return "RISE";
            case FIELD_SUNSET:        return "SET";
            case FIELD_SUN_NEXT:      return "SUN";
            case FIELD_FLOORS:        return "FLOORS";
            case FIELD_ACTIVE_MIN:    return "ACTIVE";
            case FIELD_ACTIVE_DAY:    return "TODAY";
            case FIELD_ACTIVE_GOAL:   return "WEEK";
            case FIELD_RECOVERY:      return "RECOV";
            case FIELD_MOVE_BAR:      return "MOVE";
            case FIELD_STRESS:        return "STRESS";
            case FIELD_RESPIRATION:   return "RESP";
            case FIELD_VO2MAX:        return "VO2";
            case FIELD_SPO2:          return "SPO2";
            case FIELD_HUMIDITY:      return "HUM";
            case FIELD_RAIN_CHANCE:   return "RAIN";
            case FIELD_FEELS_LIKE:    return "FEELS";
            case FIELD_HIGH_LOW:      return "HI LO";
            case FIELD_WIND:          return "WIND";
            case FIELD_CONDITION:     return "SKY";
            case FIELD_PHONE:         return "PHONE";
            case FIELD_ALARMS:        return "ALARMS";
            case FIELD_DND:           return "DND";
            case FIELD_MOON:          return "MOON";
            case FIELD_SECOND_TIME:   return "TZ2";
            case FIELD_WEEK_NUMBER:   return "WEEK";
            case FIELD_DAY_OF_YEAR:   return "DAY";
            case FIELD_CITY:          return "CITY";
        }
        return "";
    }
}
