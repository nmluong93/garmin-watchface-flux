// Purpose: Immutable data bag holding one consistent point-in-time reading of all sensor data.
// CLAUDE.md ref: Section 2.2 — Components receive a SensorSnapshot; they never read APIs directly.

import Toybox.Lang;

// All fields are read-only after construction.
// Components draw from this snapshot — they must not hold a reference across frames.
class SensorSnapshot {

    // Time
    public var hour        as Number;
    public var minute      as Number;
    public var second      as Number;

    // Date
    public var dayOfWeek   as Number;  // 0 = Sunday
    public var dayOfMonth  as Number;
    public var month       as Number;
    public var year        as Number;

    // Activity
    public var steps       as Number;
    public var stepsGoal   as Number;
    public var calories    as Number;
    public var floorsClimbed as Number;
    public var activeMinutes as Number;

    // Health
    public var heartRate   as Number;   // -1 if unavailable
    public var stress      as Number;   // -1 if unavailable
    public var bodyBattery as Number;   // -1 if unavailable
    public var spo2        as Number;   // -1 if unavailable

    // Device
    public var batteryPercent  as Number;
    public var batteryDays     as Float;
    public var isCharging      as Boolean;
    public var notificationCount as Number;

    // Weather (populated from WeatherFetcher, may be stale)
    public var weatherTemp     as Number;   // celsius, -999 if unavailable
    public var weatherCondition as Number;  // Garmin condition code
    public var weatherHumidity as Number;   // -1 if unavailable
    public var weatherIsValid  as Boolean;

    // Sun
    public var sunriseMinutes  as Number;  // minutes since midnight, -1 if unavailable
    public var sunsetMinutes   as Number;

    function initialize(
        hour as Number, minute as Number, second as Number,
        dayOfWeek as Number, dayOfMonth as Number, month as Number, year as Number,
        steps as Number, stepsGoal as Number, calories as Number,
        floorsClimbed as Number, activeMinutes as Number,
        heartRate as Number, stress as Number, bodyBattery as Number, spo2 as Number,
        batteryPercent as Number, batteryDays as Float, isCharging as Boolean,
        notificationCount as Number,
        weatherTemp as Number, weatherCondition as Number,
        weatherHumidity as Number, weatherIsValid as Boolean,
        sunriseMinutes as Number, sunsetMinutes as Number
    ) {
        self.hour             = hour;
        self.minute           = minute;
        self.second           = second;
        self.dayOfWeek        = dayOfWeek;
        self.dayOfMonth       = dayOfMonth;
        self.month            = month;
        self.year             = year;
        self.steps            = steps;
        self.stepsGoal        = stepsGoal;
        self.calories         = calories;
        self.floorsClimbed    = floorsClimbed;
        self.activeMinutes    = activeMinutes;
        self.heartRate        = heartRate;
        self.stress           = stress;
        self.bodyBattery      = bodyBattery;
        self.spo2             = spo2;
        self.batteryPercent   = batteryPercent;
        self.batteryDays      = batteryDays;
        self.isCharging       = isCharging;
        self.notificationCount = notificationCount;
        self.weatherTemp      = weatherTemp;
        self.weatherCondition = weatherCondition;
        self.weatherHumidity  = weatherHumidity;
        self.weatherIsValid   = weatherIsValid;
        self.sunriseMinutes   = sunriseMinutes;
        self.sunsetMinutes    = sunsetMinutes;
    }
}
