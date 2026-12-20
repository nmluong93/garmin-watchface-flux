// Purpose: Simulator tests of the Flux side gauge fields (data fields 5 and 6): which
// fields get a gauge arc, how full it is, and which gauge shows the live heart rate.
// Stripped from non-test builds.

import Toybox.Lang;
import Toybox.Test;

// The gauge fields are the ones with a natural 0..100% fill; text fields get none.
(:test)
function gaugeOnlyForFieldsWithProgress(logger as Test.Logger) as Boolean {
    var gauges = [FIELD_HEART_RATE, FIELD_BODY_BATTERY, FIELD_STRESS, FIELD_BATTERY,
        FIELD_STEPS, FIELD_STEPS_GOAL, FIELD_ACTIVE_GOAL, FIELD_MOVE_BAR] as Array<Number>;
    for (var i = 0; i < gauges.size(); i++) {
        Test.assertMessage(RingComponent.hasGauge(gauges[i]), "no gauge for " + gauges[i]);
    }
    var plain = [FIELD_NONE, FIELD_CITY, FIELD_SUNRISE, FIELD_CALORIES, FIELD_SECOND_TIME,
        FIELD_RESTING_HR] as Array<Number>;
    for (var i = 0; i < plain.size(); i++) {
        Test.assertMessage(!RingComponent.hasGauge(plain[i]), "gauge for " + plain[i]);
    }
    return true;
}

// The fill matches the field's value and stays in [0, 1], 0 without data.
(:test)
function gaugeProgressFollowsTheField(logger as Test.Logger) as Boolean {
    var snap = new SensorSnapshot({
        :heartRate => 120, :bodyBattery => 75, :stress => 30, :batteryPercent => 50,
        :steps => 15000, :stepsGoal => 10000, :activeMinutes => 75,
        :activeMinutesWeekGoal => 150, :moveBarLevel => 2
    });
    GaugeAssert.near(RingComponent.getProgress(FIELD_HEART_RATE, snap), 0.5f, "heart rate");
    GaugeAssert.near(RingComponent.getProgress(FIELD_BODY_BATTERY, snap), 0.75f, "body battery");
    GaugeAssert.near(RingComponent.getProgress(FIELD_STRESS, snap), 0.3f, "stress");
    GaugeAssert.near(RingComponent.getProgress(FIELD_BATTERY, snap), 0.5f, "battery");
    GaugeAssert.near(RingComponent.getProgress(FIELD_STEPS, snap), 1.0f, "steps over goal");
    GaugeAssert.near(RingComponent.getProgress(FIELD_ACTIVE_GOAL, snap), 0.5f, "active goal");
    GaugeAssert.near(RingComponent.getProgress(FIELD_MOVE_BAR, snap), 0.4f, "move bar");
    GaugeAssert.near(RingComponent.getProgress(FIELD_CITY, snap), 0.0f, "text field");

    var empty = new SensorSnapshot({:heartRate => -1, :bodyBattery => -1, :stress => -1,
        :moveBarLevel => -1});
    GaugeAssert.near(RingComponent.getProgress(FIELD_HEART_RATE, empty), 0.0f, "no heart rate");
    GaugeAssert.near(RingComponent.getProgress(FIELD_BODY_BATTERY, empty), 0.0f, "no body battery");
    GaugeAssert.near(RingComponent.getProgress(FIELD_STRESS, empty), 0.0f, "no stress");
    GaugeAssert.near(RingComponent.getProgress(FIELD_MOVE_BAR, empty), 0.0f, "no move bar");
    GaugeAssert.near(RingComponent.getProgress(FIELD_STEPS, empty), 0.0f, "no step goal");
    return true;
}

// A gauge is live (per-second heart rate) only when its own field is the heart rate.
(:test)
function liveHeartRateFollowsTheGaugeFields(logger as Test.Logger) as Boolean {
    Test.assert(FluxFace.isLiveGauge(0, FIELD_HEART_RATE, FIELD_BODY_BATTERY));
    Test.assert(!FluxFace.isLiveGauge(1, FIELD_HEART_RATE, FIELD_BODY_BATTERY));
    Test.assert(!FluxFace.isLiveGauge(0, FIELD_NONE, FIELD_HEART_RATE));
    Test.assert(FluxFace.isLiveGauge(1, FIELD_NONE, FIELD_HEART_RATE));
    Test.assert(!FluxFace.isLiveGauge(0, FIELD_NONE, FIELD_NONE));
    Test.assert(!FluxFace.isLiveGauge(1, FIELD_NONE, FIELD_NONE));
    return true;
}

// The defaults keep the original look: heart rate left, body battery right.
(:test)
function gaugeFieldDefaults(logger as Test.Logger) as Boolean {
    var settings = new SettingsManager();
    logger.debug("field 5 = " + settings.getDataField5() + ", field 6 = "
        + settings.getDataField6());
    Test.assertEqual(settings.getDataField5(), FIELD_HEART_RATE);
    Test.assertEqual(settings.getDataField6(), FIELD_BODY_BATTERY);
    return true;
}

// Test-only helper: float comparison with a small tolerance.
(:test)
class GaugeAssert {
    // Assert actual is within 0.01 of expected. Inputs: actual, expected, name for the log.
    static function near(actual as Float, expected as Float, name as String) as Void {
        var d = actual - expected;
        Test.assertMessage(d < 0.01f && d > -0.01f,
            name + ": " + actual + " instead of " + expected);
    }
}
