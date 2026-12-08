// Purpose: Immutable data bag holding one consistent point-in-time reading of all sensor data.
// CLAUDE.md ref: Section 2.2 — Components receive a SensorSnapshot; they never read APIs directly.
// NOTE: Monkey C limits initialize() to 9 arguments max. We use a Dictionary for all fields.

import Toybox.Lang;

// All fields are read-only after construction, except `second` and `heartRate`, which
// SensorCache.refreshLive() updates in place every second (no allocation in onPartialUpdate).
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

    // Extra data fields (see SettingsManager FIELD_*)
    public var activeMinutesDay     as Number;   // active minutes today
    public var activeMinutesWeekGoal as Number;   // weekly active-minutes goal, 0 if unknown
    public var moveBarLevel         as Number;   // 0..5, -1 if unavailable
    public var recoveryHours        as Number;   // hours until recovered, -1 if unavailable
    public var respirationRate      as Number;   // breaths/min, -1 if unavailable
    public var restingHeartRate     as Number;
    public var avgRestingHeartRate  as Number;   // 7-day average
    public var heartRateMin         as Number;   // lowest in the last 4 hours
    public var heartRateMax         as Number;   // highest in the last 4 hours
    // The user's heart rate zones (UserProfile.getHeartRateZones): zone 1 minimum, then
    // the maximum of zones 1..5 (6 values), or null if the watch has none. Set by
    // SensorCache after construction. Only in apps that build the :hrZones annotation
    // (faces/<face>/monkey.jungle excludeAnnotations; Flux leaves it out for Descent G1 heap).
    (:hrZones)
    public var heartRateZones       as Array<Number>? = null;
    public var vo2max               as Number;   // running VO2 max
    public var phoneConnected       as Boolean;
    public var alarmCount           as Number;
    public var doNotDisturb         as Boolean;
    // Always-on (low-power) look: set by FluxView while the watch sleeps (nobody looking).
    // Faces then draw the white time only (CLAUDE.md 4.1).
    public var isAlwaysOn           as Boolean = false;
    public var feelsLike            as Number;   // celsius
    public var tempHigh             as Number;   // celsius, today's forecast high
    public var tempLow              as Number;   // celsius, today's forecast low
    public var rainChance           as Number;   // percent
    public var windSpeedKmh         as Number;
    public var windBearing          as Number;   // degrees the wind comes from
    public var garminCondition      as Number;   // Weather.CONDITION_* code, -1 if unknown
    public var locationName         as String;   // weather observation place, e.g. a city
    public var utcMinutes           as Number;   // minutes since midnight UTC
    public var dayOfYear            as Number;
    public var weekNumber           as Number;   // ISO week
    public var moonPhase            as Number;   // 0 = new .. 4 = full .. 7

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
        activeMinutesDay = (data[:activeMinutesDay] != null) ? data[:activeMinutesDay] as Number : 0;
        activeMinutesWeekGoal = (data[:activeMinutesWeekGoal] != null) ? data[:activeMinutesWeekGoal] as Number : 0;
        moveBarLevel = (data[:moveBarLevel] != null) ? data[:moveBarLevel] as Number : -1;
        recoveryHours = (data[:recoveryHours] != null) ? data[:recoveryHours] as Number : -1;
        respirationRate = (data[:respirationRate] != null) ? data[:respirationRate] as Number : -1;
        restingHeartRate = (data[:restingHeartRate] != null) ? data[:restingHeartRate] as Number : -1;
        avgRestingHeartRate = (data[:avgRestingHeartRate] != null) ? data[:avgRestingHeartRate] as Number : -1;
        heartRateMin = (data[:heartRateMin] != null) ? data[:heartRateMin] as Number : -1;
        heartRateMax = (data[:heartRateMax] != null) ? data[:heartRateMax] as Number : -1;
        vo2max = (data[:vo2max] != null) ? data[:vo2max] as Number : -1;
        phoneConnected = (data[:phoneConnected] != null) ? data[:phoneConnected] as Boolean : false;
        alarmCount = (data[:alarmCount] != null) ? data[:alarmCount] as Number : 0;
        doNotDisturb = (data[:doNotDisturb] != null) ? data[:doNotDisturb] as Boolean : false;
        feelsLike = (data[:feelsLike] != null) ? data[:feelsLike] as Number : -999;
        tempHigh = (data[:tempHigh] != null) ? data[:tempHigh] as Number : -999;
        tempLow = (data[:tempLow] != null) ? data[:tempLow] as Number : -999;
        rainChance = (data[:rainChance] != null) ? data[:rainChance] as Number : -1;
        windSpeedKmh = (data[:windSpeedKmh] != null) ? data[:windSpeedKmh] as Number : -1;
        windBearing = (data[:windBearing] != null) ? data[:windBearing] as Number : -1;
        garminCondition = (data[:garminCondition] != null) ? data[:garminCondition] as Number : -1;
        locationName = (data[:locationName] != null) ? data[:locationName] as String : "";
        utcMinutes = (data[:utcMinutes] != null) ? data[:utcMinutes] as Number : 0;
        dayOfYear = (data[:dayOfYear] != null) ? data[:dayOfYear] as Number : 1;
        weekNumber = (data[:weekNumber] != null) ? data[:weekNumber] as Number : 1;
        moonPhase = (data[:moonPhase] != null) ? data[:moonPhase] as Number : 0;
    }
}
