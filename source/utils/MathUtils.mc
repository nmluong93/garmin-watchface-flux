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
        var phase        = daysSince - (Math.floor(daysSince / synodicMonth).toFloat() * synodicMonth);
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
    // Heart rate zone 1..5 of a heart rate, or 0 below zone 1 or when unknown.
    // Inputs: heart rate (bpm, -1 if none), zones as UserProfile.getHeartRateZones gives
    // them (zone 1 minimum, then the maximum of zones 1..5) or null. Output: 0..5.
    // -------------------------------------------------------------------------
    static function heartRateZone(hr as Number, zones as Array<Number>?) as Number {
        if (zones == null || hr <= 0) { return 0; }
        var z = zones as Array<Number>;
        if (z.size() < 6 || hr < z[0]) { return 0; }
        for (var i = 1; i < 5; i++) {
            if (hr <= z[i]) { return i; }
        }
        return 5;
    }

    // -------------------------------------------------------------------------
    // Calendar helpers. Inputs: Gregorian year, month (1-12), day (1-31).
    // -------------------------------------------------------------------------

    // Day of the year, 1..366.
    static function getDayOfYear(year as Number, month as Number, day as Number) as Number {
        var cumulative = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
        var doy = cumulative[clamp(month, 1, 12) - 1] + day;
        if (month > 2 && _isLeapYear(year)) { doy += 1; }
        return doy;
    }

    // ISO 8601 week number, 1..53 (weeks start on Monday; week 1 holds the first Thursday).
    static function getIsoWeek(year as Number, month as Number, day as Number) as Number {
        var doy = getDayOfYear(year, month, day);
        var isoDow = _isoWeekday(year, month, day);          // 1 = Monday .. 7 = Sunday
        var week = (doy - isoDow + 10) / 7;
        if (week < 1) {
            return _isoWeeksInYear(year - 1);
        }
        if (week > _isoWeeksInYear(year)) {
            return 1;
        }
        return week;
    }

    // -------------------------------------------------------------------------
    // Sunrise / sunset (NOAA almanac algorithm), pure math.
    // Inputs: latitude/longitude in degrees, day of year, local UTC offset in minutes,
    // and whether to compute sunrise (true) or sunset (false).
    // Output: local minutes since midnight, or -1 when the sun doesn't rise/set that day.
    // FREE CONSTRAINT: no sun API (Weather.getSunrise needs Connect IQ 4.1).
    // -------------------------------------------------------------------------
    static function getSunTime(
        lat as Float, lon as Float, dayOfYear as Number, utcOffsetMin as Number,
        isSunrise as Boolean
    ) as Number {
        var rad = Math.PI / 180.0;
        var lngHour = lon / 15.0;
        var t = dayOfYear + ((isSunrise ? 6.0 : 18.0) - lngHour) / 24.0;
        var m = 0.9856 * t - 3.289;
        var l = _wrap(
            m + 1.916 * Math.sin(m * rad) + 0.020 * Math.sin(2.0 * m * rad) + 282.634, 360.0);
        var ra = _wrap(Math.atan(0.91764 * Math.tan(l * rad)) / rad, 360.0);
        ra = ra + (Math.floor(l / 90.0) * 90.0 - Math.floor(ra / 90.0) * 90.0);
        ra = ra / 15.0;
        var sinDec = 0.39782 * Math.sin(l * rad);
        var cosDec = Math.cos(Math.asin(sinDec));
        var cosH = (Math.cos(90.833 * rad) - sinDec * Math.sin(lat * rad))
            / (cosDec * Math.cos(lat * rad));
        if (cosH > 1.0 || cosH < -1.0) { return -1; }
        var h = Math.acos(cosH) / rad;
        if (isSunrise) { h = 360.0 - h; }
        h = h / 15.0;
        var localT = h + ra - 0.06571 * t - 6.622;
        var ut = _wrap(localT - lngHour, 24.0);
        var minutes = (ut * 60.0).toNumber() + utcOffsetMin;
        return ((minutes % 1440) + 1440) % 1440;
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    private static function _isLeapYear(year as Number) as Boolean {
        return (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
    }

    // ISO weekday 1 = Monday .. 7 = Sunday (from the Julian Day Number).
    private static function _isoWeekday(year as Number, month as Number, day as Number) as Number {
        return (_toJulianDay(year, month, day).toNumber() % 7) + 1;
    }

    // A year has 53 ISO weeks when Jan 1 is a Thursday, or a Wednesday in a leap year.
    private static function _isoWeeksInYear(year as Number) as Number {
        var jan1 = _isoWeekday(year, 1, 1);
        if (jan1 == 4 || (jan1 == 3 && _isLeapYear(year))) { return 53; }
        return 52;
    }

    // Wrap a value into [0, range).
    private static function _wrap(value as Float or Double, range as Float) as Float {
        var v = value.toFloat();
        while (v < 0.0) { v += range; }
        while (v >= range) { v -= range; }
        return v;
    }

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
