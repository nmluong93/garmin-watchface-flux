// Purpose: Single source of truth for all sensor readings. Wraps Garmin APIs and builds SensorSnapshot.
// CLAUDE.md ref: Section 2.2 — Only SensorCache reads Garmin APIs. Components must not.

import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.UserProfile;
import Toybox.Weather;

class SensorCache {

    private var _snapshot     as SensorSnapshot?;
    private var _weatherTemp  as Number      = -999;
    private var _weatherCond  as Number      = 0;
    private var _weatherHum   as Number      = -1;
    private var _weatherValid as Boolean     = false;

    function initialize() {
        _snapshot = null;
    }

    // Build a fresh SensorSnapshot from Garmin APIs.
    // Called once per onUpdate() — results cached and passed to components.
    function refresh() as Void {
        try {
            var now      = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            var activity = ActivityMonitor.getInfo();
            var device   = System.getDeviceSettings();
            var stats    = System.getSystemStats();
            var profile  = UserProfile.getProfile();
            var sunEvent = Weather.getSunriseTime(null);

            var hr        = _getHeartRate();
            var stress    = _getStress();
            var bb        = _getBodyBattery();
            var spo2      = _getSpo2();
            var stepsGoal = (activity.stepGoal != null) ? activity.stepGoal : 10000;
            var sunriseMin = -1;
            var sunsetMin  = -1;

            if (sunEvent != null) {
                var rise = sunEvent.sunrise;
                var set  = sunEvent.sunset;
                if (rise != null) { sunriseMin = (rise / 60).toNumber() % 1440; }
                if (set  != null) { sunsetMin  = (set  / 60).toNumber() % 1440; }
            }

            _snapshot = new SensorSnapshot(
                now.hour, now.min, now.sec,
                now.day_of_week, now.day, now.month, now.year,
                (activity.steps != null) ? activity.steps : 0,
                stepsGoal,
                (activity.calories != null) ? activity.calories : 0,
                (activity.floorsClimbed != null) ? activity.floorsClimbed : 0,
                (activity.activeMinutesWeek != null) ? activity.activeMinutesWeek.total : 0,
                hr, stress, bb, spo2,
                stats.battery.toNumber(),
                stats.batteryInDays,
                stats.charging,
                device.notificationCount,
                _weatherTemp, _weatherCond, _weatherHum, _weatherValid,
                sunriseMin, sunsetMin
            );
        } catch (ex instanceof Lang.Exception) {
            // Silent fallback: keep previous snapshot if refresh fails
        }
    }

    // Returns the most recently built snapshot. Never null after first refresh().
    function getSnapshot() as SensorSnapshot {
        if (_snapshot == null) {
            refresh();
        }
        return _snapshot as SensorSnapshot;
    }

    // Called by WeatherFetcher after loading from storage.
    // CLAUDE.md Section 4.2: weather data injected here, not fetched inside components.
    function updateWeather(
        temp as Number, condition as Number, humidity as Number, valid as Boolean
    ) as Void {
        _weatherTemp  = temp;
        _weatherCond  = condition;
        _weatherHum   = humidity;
        _weatherValid = valid;
    }

    // -------------------------------------------------------------------------
    // Private sensor helpers — each returns -1 on failure
    // -------------------------------------------------------------------------

    private function _getHeartRate() as Number {
        try {
            var info = Activity.getActivityInfo();
            if (info != null && info.currentHeartRate != null) {
                return info.currentHeartRate;
            }
            if (Toybox has :SensorHistory) {
                var iter = SensorHistory.getHeartRateHistory({:period => 1});
                var sample = iter.next();
                if (sample != null && sample.data != null) {
                    return sample.data;
                }
            }
        } catch (ex instanceof Lang.Exception) {}
        return -1;
    }

    private function _getStress() as Number {
        try {
            if (Toybox has :SensorHistory) {
                var iter = SensorHistory.getStressHistory({:period => 1});
                var sample = iter.next();
                if (sample != null && sample.data != null) {
                    return sample.data;
                }
            }
        } catch (ex instanceof Lang.Exception) {}
        return -1;
    }

    private function _getBodyBattery() as Number {
        try {
            if (Toybox has :SensorHistory) {
                var iter = SensorHistory.getBodyBatteryHistory({:period => 1});
                var sample = iter.next();
                if (sample != null && sample.data != null) {
                    return sample.data;
                }
            }
        } catch (ex instanceof Lang.Exception) {}
        return -1;
    }

    private function _getSpo2() as Number {
        try {
            if (Toybox has :SensorHistory) {
                var iter = SensorHistory.getPulseOxHistory({:period => 1});
                var sample = iter.next();
                if (sample != null && sample.data != null) {
                    return sample.data;
                }
            }
        } catch (ex instanceof Lang.Exception) {}
        return -1;
    }
}
