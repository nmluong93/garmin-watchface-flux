// Purpose: Pure math utility functions — moon phase, sun position. No APIs, no network, no cost.
// CLAUDE.md ref: FREE CONSTRAINT — all calculations are offline math only, zero API cost.

import Toybox.Lang;
import Toybox.Math;

class MathUtils {

    // -------------------------------------------------------------------------
    // Moon Phase — pure astronomical math, no API required
    // Returns phase index 0–7:
    //   0=New, 1=Waxing Crescent, 2=First Quarter, 3=Waxing Gibbous,
    //   4=Full, 5=Waning Gibbous, 6=Last Quarter, 7=Waning Crescent
    // FREE CONSTRAINT: No moon phase API — computed from Julian Day Number.
    // -------------------------------------------------------------------------
    static function getMoonPhase(year as Number, month as Number, day as Number) as Number {
        // Convert to Julian Day Number
        var jdn = _toJulianDay(year, month, day);
        // Known new moon: Jan 6, 2000 = JDN 2451549.5
        var knownNewMoon = 2451549.5;
        var synodicMonth = 29.53058867;
        var daysSince    = jdn - knownNewMoon;
        // Monkey C has no float modulo: subtract whole synodic cycles instead.
        var cycles       = (daysSince / synodicMonth).toNumber();
        var phase        = daysSince - (cycles * synodicMonth);
        if (phase < 0) { phase += synodicMonth; }
        // Map 0–29.5 days to 0–7 phase index
        return ((phase / synodicMonth) * 8.0).toNumber() % 8;
    }

    // Moon phase emoji — no drawable asset needed.
    static function moonPhaseIcon(phaseIndex as Number) as String {
        var icons = ["🌑","🌒","🌓","🌔","🌕","🌖","🌗","🌘"];
        return icons[phaseIndex % 8];
    }

    // -------------------------------------------------------------------------
    // Steps progress — clamp and normalize to [0.0, 1.0]
    // -------------------------------------------------------------------------
    static function stepsProgress(steps as Number, goal as Number) as Float {
        if (goal <= 0) { return 0.0f; }
        var p = steps.toFloat() / goal.toFloat();
        return (p > 1.0f) ? 1.0f : (p < 0.0f) ? 0.0f : p;
    }

    // -------------------------------------------------------------------------
    // Clamp a value to [min, max]
    // -------------------------------------------------------------------------
    static function clamp(value as Number, minVal as Number, maxVal as Number) as Number {
        if (value < minVal) { return minVal; }
        if (value > maxVal) { return maxVal; }
        return value;
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    private static function _toJulianDay(year as Number, month as Number, day as Number) as Float {
        var a = (14 - month) / 12;
        var y = year + 4800 - a;
        var m = month + 12 * a - 3;
        return (day
            + (153 * m + 2) / 5
            + 365 * y
            + y / 4
            - y / 100
            + y / 400
            - 32045).toFloat();
    }
}
