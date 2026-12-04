// Purpose: Simulator tests for the data field options on the target device (FR55).
// They read every option's data through the real SensorCache path and draw it, so a
// device API the watch lacks fails here ("Symbol Not Found") instead of on the wrist.
// Stripped from non-test builds.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;

// Every option offered in settings.xml (keep in sync; tests/test_data_fields.py checks it).
(:test)
const ALL_FIELD_IDS = [
        FIELD_STEPS, FIELD_STEPS_GOAL, FIELD_DISTANCE, FIELD_CALORIES, FIELD_ACTIVE_MIN,
        FIELD_ACTIVE_DAY, FIELD_ACTIVE_GOAL, FIELD_MOVE_BAR, FIELD_RECOVERY,
        FIELD_HEART_RATE, FIELD_RESTING_HR, FIELD_AVG_RESTING_HR, FIELD_HR_MIN, FIELD_HR_MAX,
        FIELD_BODY_BATTERY, FIELD_STRESS, FIELD_RESPIRATION, FIELD_VO2MAX,
        FIELD_CITY, FIELD_CONDITION, FIELD_RAIN_CHANCE, FIELD_HUMIDITY, FIELD_FEELS_LIKE,
        FIELD_HIGH_LOW, FIELD_WIND, FIELD_SUNRISE, FIELD_SUNSET, FIELD_SUN_NEXT,
        FIELD_SECOND_TIME, FIELD_WEEK_NUMBER, FIELD_DAY_OF_YEAR, FIELD_MOON,
        FIELD_BATTERY, FIELD_BATTERY_DAYS, FIELD_NOTIFICATIONS, FIELD_PHONE, FIELD_ALARMS,
        FIELD_DND
] as Array<Number>;

// Every field gives non-empty text and an icon id, in both units and a non-zero time zone.
(:test)
function everyFieldHasTextAndIcon(logger as Test.Logger) as Boolean {
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    var ids = ALL_FIELD_IDS;
    for (var i = 0; i < ids.size(); i++) {
        var c = MetricsComponent.getFieldText(ids[i], snap, "C", 0);
        var f = MetricsComponent.getFieldText(ids[i], snap, "F", 330);
        Test.assertMessage(c != null && (c as String).length() > 0, "no text for " + ids[i]);
        Test.assertMessage(f != null && (f as String).length() > 0, "no F text for " + ids[i]);
        var icon = MetricsComponent.getFieldIcon(ids[i], snap);
        Test.assertMessage(icon >= 0, "bad icon for " + ids[i]);
        logger.debug(ids[i] + " = " + c);
    }
    Test.assertMessage(MetricsComponent.getFieldText(FIELD_NONE, snap, "C", 0) == null,
        "FIELD_NONE should draw nothing");
    return true;
}

// The new snapshot values are in sane ranges on the device.
(:test)
function snapshotExtraFieldsInRange(logger as Test.Logger) as Boolean {
    var cache = new SensorCache();
    cache.refresh();
    var snapshot = cache.getSnapshot();
    Test.assertMessage(snapshot.dayOfYear >= 1 && snapshot.dayOfYear <= 366,
        "dayOfYear " + snapshot.dayOfYear);
    Test.assertMessage(snapshot.weekNumber >= 1 && snapshot.weekNumber <= 53,
        "week " + snapshot.weekNumber);
    Test.assertMessage(snapshot.moonPhase >= 0 && snapshot.moonPhase <= 7,
        "moon " + snapshot.moonPhase);
    Test.assertMessage(snapshot.utcMinutes >= 0 && snapshot.utcMinutes < 1440,
        "utc " + snapshot.utcMinutes);
    Test.assertMessage(snapshot.rainChance >= -1 && snapshot.rainChance <= 100,
        "rain " + snapshot.rainChance);
    Test.assertMessage(snapshot.weatherHumidity >= -1 && snapshot.weatherHumidity <= 100,
        "humidity " + snapshot.weatherHumidity);
    Test.assertMessage(snapshot.moveBarLevel >= -1 && snapshot.moveBarLevel <= 5,
        "move " + snapshot.moveBarLevel);
    Test.assertMessage(snapshot.sunriseMinutes >= -1 && snapshot.sunriseMinutes < 1440, "sunrise");
    Test.assertMessage(snapshot.sunsetMinutes >= -1 && snapshot.sunsetMinutes < 1440, "sunset");
    logger.debug("city=" + snapshot.locationName + " cond=" + snapshot.garminCondition
        + " rain=" + snapshot.rainChance + " hum=" + snapshot.weatherHumidity
        + " sun=" + snapshot.sunriseMinutes + "/" + snapshot.sunsetMinutes);
    return true;
}

// Every weather condition code maps to an icon and a name without throwing.
(:test)
function everyConditionCodeMaps(logger as Test.Logger) as Boolean {
    for (var code = -1; code <= 53; code++) {
        var icon = MetricsComponent.conditionIcon(code);
        Test.assertMessage(icon > 0, "no icon for condition " + code);
        Test.assertMessage(MetricsComponent.conditionName(code).length() > 0, "no name");
    }
    return true;
}

// Draw every field in every slot, every icon, and the live heart rate path.
(:test)
function everyFieldDrawsInEverySlot(logger as Test.Logger) as Boolean {
    var dev = System.getDeviceSettings();
    var target = new Graphics.BufferedBitmap({
        :width   => dev.screenWidth,
        :height  => dev.screenHeight,
        :palette => [Graphics.COLOR_BLACK, Graphics.COLOR_WHITE,
                     Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLUE]
    });
    var dc = target.getDc();
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    var metrics = new MetricsComponent();
    var weather = new WeatherComponent();
    var settings = new SettingsManager();
    var ids = ALL_FIELD_IDS;
    var cx = dev.screenWidth / 2;
    var cy = dev.screenHeight / 2;
    for (var i = 0; i < ids.size(); i++) {
        var text = MetricsComponent.getFieldText(ids[i], snap, "C", 0) as String;
        var icon = MetricsComponent.getFieldIcon(ids[i], snap);
        var upper  = cy + LayoutUtils.scale(dc, MetricsComponent.ROW_UPPER1);
        var bottom = cy + LayoutUtils.scale(dc, MetricsComponent.ROW_BOTTOM);
        MetricsComponent.drawSideItem(dc, cx, upper, MetricsComponent.SIDE_LEFT, icon, text);
        MetricsComponent.drawSideItem(dc, cx, upper, MetricsComponent.SIDE_RIGHT, icon, text);
        MetricsComponent.drawSideItem(dc, cx, bottom, MetricsComponent.SIDE_CENTER, icon, text);
    }
    for (var id = 0; id <= DrawUtils.ICON_CALENDAR; id++) {
        DrawUtils.drawIcon(dc, cx, cy, id);
    }
    metrics.draw(dc, snap, settings);
    weather.draw(dc, snap, settings.getWeatherUnit());
    cache.refreshLive();
    var clip = MetricsComponent.getHeartRateClip(dc);
    dc.setClip(clip[0], clip[1], clip[2], clip[3]);
    metrics.drawHeartRate(dc, snap);
    dc.clearClip();
    return true;
}

// The city name is trimmed to fit a side slot.
(:test)
function cityNameIsTrimmed(logger as Test.Logger) as Boolean {
    var snap = new SensorSnapshot({:locationName => "Thanh pho Ho Chi Minh, VN"});
    var text = MetricsComponent.getFieldText(FIELD_CITY, snap, "C", 0) as String;
    Test.assertMessage(text.length() <= MetricsComponent.CITY_MAX_CHARS, "too long: " + text);
    Test.assertEqualMessage(
        MetricsComponent.getFieldText(FIELD_CITY,
            new SensorSnapshot({:locationName => "Hanoi, VN"}), "C", 0),
        "Hanoi", "comma part should be dropped");
    Test.assertEqualMessage(
        MetricsComponent.getFieldText(FIELD_CITY, new SensorSnapshot({}), "C", 0), "--",
        "no place should show --");
    return true;
}

// Formatting of the new fields from known values.
(:test)
function fieldFormatting(logger as Test.Logger) as Boolean {
    var s = new SensorSnapshot({
        :steps => 6400, :stepsGoal => 10000, :rainChance => 40, :weatherHumidity => 72,
        :windSpeedKmh => 16, :windBearing => 45, :tempHigh => 31, :tempLow => 24,
        :utcMinutes => 23 * 60 + 30, :weekNumber => 49, :dayOfYear => 338, :moonPhase => 4,
        :hour => 17, :minute => 0, :sunriseMinutes => 6 * 60, :sunsetMinutes => 17 * 60 + 30,
        :recoveryHours => 12, :phoneConnected => true
    });
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_STEPS_GOAL, s, "C", 0), "64%");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_RAIN_CHANCE, s, "C", 0), "40%");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_HUMIDITY, s, "C", 0), "72%");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_WIND, s, "C", 0), "16NE");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_WIND, s, "F", 0), "10NE");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_HIGH_LOW, s, "C", 0), "31/24");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_HIGH_LOW, s, "F", 0), "87/75");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_SECOND_TIME, s, "C", 420), "06:30");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_WEEK_NUMBER, s, "C", 0), "W49");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_DAY_OF_YEAR, s, "C", 0), "D338");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_MOON, s, "C", 0), "Full");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_SUN_NEXT, s, "C", 0), "0h30");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_RECOVERY, s, "C", 0), "12h");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_PHONE, s, "C", 0), "On");
    Test.assertEqual(MetricsComponent.getFieldText(FIELD_FEELS_LIKE, s, "C", 0), "--°");
    return true;
}
