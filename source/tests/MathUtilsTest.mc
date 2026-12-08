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

(:test)
function mathUtilsMoonPhaseInRange(logger as Test.Logger) as Boolean {
    for (var day = 1; day <= 28; day++) {
        var phase = MathUtils.getMoonPhase(2026, 12, day);
        Test.assertMessage(phase >= 0 && phase <= 7, "moon phase out of range: " + phase);
    }
    return true;
}
