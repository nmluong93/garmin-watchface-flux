// Purpose: Single source of truth for all sensor readings. Wraps Garmin APIs and builds SensorSnapshot.
// CLAUDE.md ref: Section 2.2 — Only SensorCache reads Garmin APIs. Components must not.

import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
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

            var hr        = _getHeartRate();
            var stress    = _getStress();
            var bb        = _getBodyBattery();
            var spo2      = _getSpo2();
            var stepsGoal = (activity.stepGoal != null) ? activity.stepGoal : 10000;

            // Optional members: reading one the device lacks (e.g. floorsClimbed on the
            // barometer-less Forerunner 55) is a fatal Symbol Not Found error that
            // try/catch cannot catch, so every optional member is checked with `has`.
            var distanceCm = 0;
            if (activity has :distance && activity.distance != null) {
                distanceCm = activity.distance;
            }
            var floors = 0;
            if (activity has :floorsClimbed && activity.floorsClimbed != null) {
                floors = activity.floorsClimbed;
            }
            var activeMin = 0;
            if (activity has :activeMinutesWeek && activity.activeMinutesWeek != null) {
                activeMin = activity.activeMinutesWeek.total;
            }
            var batteryDays = 0.0f;
            if (stats has :batteryInDays && stats.batteryInDays != null) {
                batteryDays = stats.batteryInDays;
            }
            var charging = false;
            if (stats has :charging && stats.charging != null) {
                charging = stats.charging;
            }
            var sunriseMin = -1;
            var sunsetMin  = -1;

            // Weather: phone-pushed data (WeatherFetcher) wins; otherwise fall back to the
            // watch's own Garmin weather, synced free by Garmin Connect (FREE CONSTRAINT:
            // no API key, no network call from the watch face).
            var wxTemp  = _weatherTemp;
            var wxCond  = _weatherCond;
            var wxHum   = _weatherHum;
            var wxValid = _weatherValid;
            if (!wxValid) {
                var cc = _getGarminConditions();
                if (cc != null && cc.temperature != null) {
                    wxTemp  = cc.temperature.toNumber();
                    wxHum   = (cc.relativeHumidity != null) ? cc.relativeHumidity.toNumber() : -1;
                    wxValid = true;
                }
            }

            _snapshot = new SensorSnapshot({
                :hour             => now.hour,
                :minute           => now.min,
                :second           => now.sec,
                :dayOfWeek        => now.day_of_week,
                :dayOfMonth       => now.day,
                :month            => now.month,
                :year             => now.year,
                :steps            => (activity.steps != null) ? activity.steps : 0,
                :distanceCm       => distanceCm,
                :stepsGoal        => stepsGoal,
                :calories         => (activity.calories != null) ? activity.calories : 0,
                :floorsClimbed    => floors,
                :activeMinutes    => activeMin,
                :heartRate        => hr,
                :stress           => stress,
                :bodyBattery      => bb,
                :spo2             => spo2,
                :batteryPercent   => stats.battery.toNumber(),
                :batteryDays      => batteryDays,
                :isCharging       => charging,
                :notificationCount => device.notificationCount,
                :weatherTemp      => wxTemp,
                :weatherCondition => wxCond,
                :weatherHumidity  => wxHum,
                :weatherIsValid   => wxValid,
                :sunriseMinutes   => sunriseMin,
                :sunsetMinutes    => sunsetMin
            });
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
            if (Toybox has :SensorHistory && SensorHistory has :getHeartRateHistory) {
                var iter = SensorHistory.getHeartRateHistory({:period => 1});
                var sample = iter.next();
                if (sample != null && sample.data != null) {
                    return sample.data.toNumber();
                }
            }
        } catch (ex instanceof Lang.Exception) {}
        return -1;
    }

    // Garmin's own current conditions (API 3.2+), or null when unavailable.
    private function _getGarminConditions() as Weather.CurrentConditions? {
        try {
            if (Toybox has :Weather && Weather has :getCurrentConditions) {
                return Weather.getCurrentConditions();
            }
        } catch (ex instanceof Lang.Exception) {}
        return null;
    }

    private function _getStress() as Number {
        try {
            if (Toybox has :SensorHistory && SensorHistory has :getStressHistory) {
                var iter = SensorHistory.getStressHistory({:period => 1});
                var sample = iter.next();
                if (sample != null && sample.data != null) {
                    return sample.data.toNumber();
                }
            }
        } catch (ex instanceof Lang.Exception) {}
        return -1;
    }

    private function _getBodyBattery() as Number {
        try {
            if (Toybox has :SensorHistory && SensorHistory has :getBodyBatteryHistory) {
                var iter = SensorHistory.getBodyBatteryHistory({:period => 1});
                var sample = iter.next();
                if (sample != null && sample.data != null) {
                    return sample.data.toNumber();
                }
            }
        } catch (ex instanceof Lang.Exception) {}
        return -1;
    }

    private function _getSpo2() as Number {
        try {
            if (Toybox has :SensorHistory && SensorHistory has :getPulseOxHistory) {
                var iter = SensorHistory.getPulseOxHistory({:period => 1});
                var sample = iter.next();
                if (sample != null && sample.data != null) {
                    return sample.data.toNumber();
                }
            }
        } catch (ex instanceof Lang.Exception) {}
        return -1;
    }
}
