// Purpose: Simulator unit tests for MathUtils pure functions.
// (:test) code is stripped from normal and release builds.

import Toybox.Lang;
import Toybox.Test;

(:test)
function mathUtilsClamp(logger as Test.Logger) as Boolean {
    Test.assertEqual(MathUtils.clamp(-5, 0, 6), 0);
    Test.assertEqual(MathUtils.clamp(3, 0, 6), 3);
    Test.assertEqual(MathUtils.clamp(9, 0, 6), 6);
    return true;
}

(:test)
function mathUtilsStepsProgress(logger as Test.Logger) as Boolean {
    Test.assertEqual(MathUtils.stepsProgress(5000, 10000), 0.5f);
    Test.assertEqual(MathUtils.stepsProgress(20000, 10000), 1.0f);
    Test.assertEqual(MathUtils.stepsProgress(100, 0), 0.0f);
    return true;
}

// Zones as UserProfile.getHeartRateZones gives them: zone 1 from 95, zone maxima after.
(:test)
function mathUtilsHeartRateZone(logger as Test.Logger) as Boolean {
    var zones = [95, 114, 133, 152, 171, 190] as Array<Number>;
    Test.assertEqual(MathUtils.heartRateZone(62, zones), 0);
    Test.assertEqual(MathUtils.heartRateZone(95, zones), 1);
    Test.assertEqual(MathUtils.heartRateZone(114, zones), 1);
    Test.assertEqual(MathUtils.heartRateZone(115, zones), 2);
    Test.assertEqual(MathUtils.heartRateZone(152, zones), 3);
    Test.assertEqual(MathUtils.heartRateZone(153, zones), 4);
    Test.assertEqual(MathUtils.heartRateZone(172, zones), 5);
    Test.assertEqual(MathUtils.heartRateZone(250, zones), 5);
    Test.assertEqual(MathUtils.heartRateZone(-1, zones), 0);
    Test.assertEqual(MathUtils.heartRateZone(150, null), 0);
    Test.assertEqual(MathUtils.heartRateZone(150, [100, 120] as Array<Number>), 0);
    return true;
}

(:test)
function mathUtilsMoonPhaseInRange(logger as Test.Logger) as Boolean {
    for (var day = 1; day <= 28; day++) {
        var phase = MathUtils.getMoonPhase(2026, 12, day);
        Test.assertMessage(phase >= 0 && phase <= 7, "moon phase out of range: " + phase);
    }
    return true;
}
