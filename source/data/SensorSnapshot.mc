// Purpose: Immutable data bag holding one consistent point-in-time reading of all sensor data.
// CLAUDE.md ref: Section 2.2 — Components receive a SensorSnapshot; they never read APIs directly.
// NOTE: Monkey C limits initialize() to 9 arguments max. We use a Dictionary for all fields.

import Toybox.Lang;

// All fields are read-only after construction.
// Components draw from this snapshot — they must not hold a reference across frames.
// Usage: var snap = new SensorSnapshot({:hour => 12, :minute => 0, ...});
class SensorSnapshot {

    // Time
    public var hour        as Number;
    public var minute      as Number;
    public var second      as Number;

    // Date
    public var dayOfWeek   as Number;  // 1 = Sunday .. 7 = Saturday
    public var dayOfMonth  as Number;
    public var month       as Number;
    public var year        as Number;

    // Activity
    public var steps       as Number;
    public var distanceCm  as Number;  // today's distance in centimetres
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

    // Accepts a Dictionary with all snapshot values.
    // All keys are symbols matching field names (e.g. :hour, :minute, etc.)
    // Missing keys default to safe zero/false values.
    function initialize(data as Dictionary) {
        hour              = (data[:hour]              != null) ? data[:hour]              as Number  : 0;
        minute            = (data[:minute]            != null) ? data[:minute]            as Number  : 0;
        second            = (data[:second]            != null) ? data[:second]            as Number  : 0;
        dayOfWeek         = (data[:dayOfWeek]         != null) ? data[:dayOfWeek]         as Number  : 1;
        dayOfMonth        = (data[:dayOfMonth]        != null) ? data[:dayOfMonth]        as Number  : 1;
        month             = (data[:month]             != null) ? data[:month]             as Number  : 1;
        year              = (data[:year]              != null) ? data[:year]              as Number  : 2024;
        steps             = (data[:steps]             != null) ? data[:steps]             as Number  : 0;
        distanceCm        = (data[:distanceCm]        != null) ? data[:distanceCm]        as Number  : 0;
        stepsGoal         = (data[:stepsGoal]         != null) ? data[:stepsGoal]         as Number  : 0;
        calories          = (data[:calories]          != null) ? data[:calories]          as Number  : 0;
        floorsClimbed     = (data[:floorsClimbed]     != null) ? data[:floorsClimbed]     as Number  : 0;
        activeMinutes     = (data[:activeMinutes]     != null) ? data[:activeMinutes]     as Number  : 0;
        heartRate         = (data[:heartRate]         != null) ? data[:heartRate]         as Number  : -1;
        stress            = (data[:stress]            != null) ? data[:stress]            as Number  : -1;
        bodyBattery       = (data[:bodyBattery]       != null) ? data[:bodyBattery]       as Number  : -1;
        spo2              = (data[:spo2]              != null) ? data[:spo2]              as Number  : -1;
        batteryPercent    = (data[:batteryPercent]    != null) ? data[:batteryPercent]    as Number  : 0;
        batteryDays       = (data[:batteryDays]       != null) ? data[:batteryDays]       as Float   : 0.0f;
        isCharging        = (data[:isCharging]        != null) ? data[:isCharging]        as Boolean : false;
        notificationCount = (data[:notificationCount] != null) ? data[:notificationCount] as Number  : 0;
        weatherTemp       = (data[:weatherTemp]       != null) ? data[:weatherTemp]       as Number  : -999;
        weatherCondition  = (data[:weatherCondition]  != null) ? data[:weatherCondition]  as Number  : 0;
        weatherHumidity   = (data[:weatherHumidity]   != null) ? data[:weatherHumidity]   as Number  : -1;
        weatherIsValid    = (data[:weatherIsValid]    != null) ? data[:weatherIsValid]    as Boolean : false;
        sunriseMinutes    = (data[:sunriseMinutes]    != null) ? data[:sunriseMinutes]    as Number  : -1;
        sunsetMinutes     = (data[:sunsetMinutes]     != null) ? data[:sunsetMinutes]     as Number  : -1;
    }
}
