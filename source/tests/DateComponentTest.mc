// Purpose: Simulator unit tests for DateComponent day/month name lookups.
// Run with: monkeydo <prg built with -t> <device> -t  (see scripts/ci/run-simulator-tests.sh)
// (:test) code is stripped from normal and release builds.

import Toybox.Lang;
import Toybox.Test;

// Regression: Gregorian day_of_week 7 (Saturday) used to index past the end of DAY_NAMES.
(:test)
function dateComponentDayNamesMatchGregorian(logger as Test.Logger) as Boolean {
    var date = new DateComponent();
    var expected = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    for (var dow = 1; dow <= 7; dow++) {
        Test.assertEqualMessage(date.getDayName(dow), expected[dow - 1],
            "day_of_week " + dow + " should be " + expected[dow - 1]);
    }
    return true;
}

// Out-of-range input must clamp instead of throwing (a throw in draw() crashes the face).
(:test)
function dateComponentDayNameClampsOutOfRange(logger as Test.Logger) as Boolean {
    var date = new DateComponent();
    Test.assertEqual(date.getDayName(0), "SUN");
    Test.assertEqual(date.getDayName(8), "SAT");
    return true;
}

(:test)
function dateComponentMonthNames(logger as Test.Logger) as Boolean {
    var date = new DateComponent();
    Test.assertEqual(date.getMonthName(1), "JAN");
    Test.assertEqual(date.getMonthName(12), "DEC");
    Test.assertEqual(date.getMonthName(0), "JAN");
    Test.assertEqual(date.getMonthName(13), "DEC");
    return true;
}
