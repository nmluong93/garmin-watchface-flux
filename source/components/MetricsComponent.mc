// Purpose: Stateless renderer for the data fields around the time (steps, HR, battery, etc.)
// CLAUDE.md ref: Section 2.1 — Stateless. Section 5 — fields driven by SettingsManager only.

import Toybox.Graphics;
import Toybox.Lang;

class MetricsComponent {

    // Layout grid (offsets from the screen centre) in 208 px design units; scaled to the
    // real screen with LayoutUtils.scale() at draw time.
    // Side items hug a fixed centre gutter: icon next to the gutter, text outside it.
    public static const GUTTER       = 10;   // half-width of the empty centre gap
    public static const ICON_W       = 10;   // icon box width (times the icon zoom)
    public static const TEXT_GAP     = 3;    // space between an icon and its text
    public static const GAUGE_ICON_X = 24;   // gauge icon offset from the gauge centre
    public static const COL_X        = 44;   // gauge centres
    public static const ROW_TOP      = -72;
    public static const ROW_UPPER1   = -52;
    public static const ROW_UPPER2   = -32;
    public static const ROW_DATE     = 34;
    public static const ROW_LOWER    = 56;
    public static const ROW_BOTTOM   = 78;

    // Which side of the gutter a field sits on.
    public static const SIDE_LEFT   = -1;
    public static const SIDE_CENTER = 0;
    public static const SIDE_RIGHT  = 1;

    public static const CITY_MAX_CHARS = 10;

    function initialize() {}

    // Draw the data fields around the time:
    //   battery (top) / field 1 | field 2 / [temperature] | field 3 /
    //   TIME / date / heart rate (gauge) | body battery (gauge) / field 4 (bottom).
    // Inputs: dc, the sensor snapshot, settings (the user's field choices, read only
    // through SettingsManager getters per CLAUDE.md Section 2.3), and the sub-display box
    // [x, y, w, h] of Instinct-style watches or null. The sub-display covers the right
    // side of both upper rows there, so field 2 moves into it and field 3 is left out.
    function draw(
        dc as Dc, snapshot as SensorSnapshot, settings as SettingsManager,
        subscreen as [Number, Number, Number, Number]?
    ) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_TOP), SIDE_CENTER, FIELD_BATTERY,
            snapshot, settings);
        _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_UPPER1), SIDE_LEFT,
            settings.getDataField1(), snapshot, settings);
        if (subscreen == null) {
            _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_UPPER1), SIDE_RIGHT,
                settings.getDataField2(), snapshot, settings);
        } else {
            _drawField(dc, subscreen[0] + subscreen[2] / 2, subscreen[1] + subscreen[3] / 2,
                SIDE_CENTER, settings.getDataField2(), snapshot, settings);
        }
        if (subscreen == null) {
            _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_UPPER2), SIDE_RIGHT,
                settings.getDataField3(), snapshot, settings);
        }
        _drawField(dc, cx, cy + LayoutUtils.scale(dc, ROW_BOTTOM), SIDE_CENTER,
            settings.getDataField4(), snapshot, settings);

        // Gauge values: number centred in the gauge, icon on the gutter side.
        var colX   = LayoutUtils.scale(dc, COL_X);
        var gaugeY = cy + LayoutUtils.scale(dc, ROW_LOWER);
        _drawGaugeValue(dc, cx - colX, gaugeY, SIDE_LEFT, FIELD_HEART_RATE, snapshot);
        _drawGaugeValue(dc, cx + colX, gaugeY, SIDE_RIGHT, FIELD_BODY_BATTERY, snapshot);
    }

    // Draw `text` with an icon next to the centre gutter on the given side, or as a
    // centred icon+text group when side is SIDE_CENTER. Shared with WeatherComponent.
    static function drawSideItem(
        dc as Dc, cx as Number, y as Number, side as Number, iconId as Number, text as String
    ) as Void {
        var font   = FontUtils.getSmall();
        var just   = Graphics.TEXT_JUSTIFY_VCENTER;
        var gutter = LayoutUtils.scale(dc, GUTTER);
        var iconW  = ICON_W * LayoutUtils.getIconScale(dc);
        var gap    = LayoutUtils.scale(dc, TEXT_GAP);
        var iconX;
        var textX;
        if (side == SIDE_LEFT) {
            iconX = cx - gutter - iconW / 2;
            textX = cx - gutter - iconW - gap;
            just |= Graphics.TEXT_JUSTIFY_RIGHT;
        } else if (side == SIDE_RIGHT) {
            iconX = cx + gutter + iconW / 2;
            textX = cx + gutter + iconW + gap;
            just |= Graphics.TEXT_JUSTIFY_LEFT;
        } else {
            var left = cx - (iconW + gap + dc.getTextWidthInPixels(text, font)) / 2;
            iconX = left + iconW / 2;
            textX = left + iconW + gap;
            just |= Graphics.TEXT_JUSTIFY_LEFT;
        }
        DrawUtils.drawIcon(dc, iconX, y, iconId);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(textX, y, font, text, just);
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    // Render one field: pick its icon and compact value, then lay it out by side.
    // Adding a new field: add a case here and in SettingsManager — nowhere else.
    private function _drawField(
        dc as Dc, cx as Number, y as Number, side as Number, fieldId as Number,
        snapshot as SensorSnapshot, settings as SettingsManager
    ) as Void {
        var value  = getFieldText(fieldId, snapshot, settings.getWeatherUnit(),
            settings.getSecondTimeZoneMinutes());
        var iconId = getFieldIcon(fieldId, snapshot);
        if (value == null) { return; }
        drawSideItem(dc, cx, y, side, iconId, value as String);
    }

    // Clip rectangle [x, y, w, h] around the heart rate number inside the left gauge.
    // Sized from the real font so 3 digits always fit; DynamicLayer redraws the gauge
    // under the same clip, so an overlap with the arc is repainted, never left blank.
    // Input: dc of the screen. Output: the rectangle (allocated once by FluxView.onLayout).
    static function getHeartRateClip(dc as Dc) as [Number, Number, Number, Number] {
        var font = FontUtils.getSmall();
        var w    = dc.getTextWidthInPixels("888", font) + 2;
        var h    = dc.getFontHeight(font);
        var x    = dc.getWidth() / 2 - LayoutUtils.scale(dc, COL_X);
        var y    = dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_LOWER);
        return [x - w / 2, y - h / 2, w, h];
    }

    // Redraw only the live heart rate number (called from onPartialUpdate with the dc
    // clipped to getHeartRateClip). Inputs: dc and the snapshot.
    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot) as Void {
        try {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            var x = dc.getWidth() / 2 - LayoutUtils.scale(dc, COL_X);
            var y = dc.getHeight() / 2 + LayoutUtils.scale(dc, ROW_LOWER);
            _drawGaugeValue(dc, x, y, SIDE_LEFT, FIELD_HEART_RATE, snapshot);
        } catch (ex instanceof Lang.Exception) {
            // Never let a draw throw (CLAUDE.md 6.2)
        }
    }

    // Number centred inside a side gauge, icon just inside it towards the centre.
    private function _drawGaugeValue(
        dc as Dc, x as Number, y as Number, side as Number, fieldId as Number,
        snapshot as SensorSnapshot
    ) as Void {
        var value = getFieldText(fieldId, snapshot, "C", 0);
        if (value == null) { return; }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, FontUtils.getSmall(), value as String,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        // Icon on the open side of the gauge, facing the centre of the screen.
        var offset = LayoutUtils.scale(dc, GAUGE_ICON_X);
        var iconX  = (side == SIDE_LEFT) ? x + offset : x - offset;
        DrawUtils.drawIcon(dc, iconX, y, getFieldIcon(fieldId, snapshot));
    }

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
    // thermometer when the condition is unknown. Shared with WeatherComponent.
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

    private static function _formatSteps(steps as Number) as String {
        if (steps >= 10000) { return (steps / 1000.0f).format("%.1f") + "k"; }
        return steps.toString();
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

    private function _batteryColor(pct as Number) as Number {
        if (pct <= 15) { return 0xFF2020; }  // Red: critical
        if (pct <= 30) { return 0xFF8C00; }  // Orange: low
        return 0x00C800;                      // Green: OK
    }
}
