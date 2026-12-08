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

    // Slow-changing values, recomputed at most every SLOW_REFRESH_SEC (battery: 4.3/4.1).
    private static const SLOW_REFRESH_SEC = 10 * 60;
    private static const HR_RANGE_SEC     = 4 * 60 * 60;
    private var _slowAt       as Number      = 0;
    private var _stale        as Boolean     = true;
    private var _hrMin        as Number      = -1;
    private var _hrMax        as Number      = -1;
    (:hrZones)
    private var _hrZones      as Array<Number>? = null;
    private var _sunRise      as Number      = -1;
    private var _sunSet       as Number      = -1;

    function initialize() {
        _snapshot = null;
    }

    // Build a fresh SensorSnapshot from Garmin APIs — once per minute. Called from every
    // onUpdate(): after a wrist turn the watch calls it every second for a few seconds, and
    // within the same minute only the seconds and live heart rate change (refreshLive), so
    // the sensor history, weather and the snapshot allocation run once a minute.
    function refresh() as Void {
        if (!_stale && _snapshot != null) {
            var clock = System.getClockTime();
            var snap = _snapshot as SensorSnapshot;
            if (clock.min == snap.minute && clock.hour == snap.hour) {
                refreshLive();
                return;
            }
        }
        _stale = false;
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
            var clock      = System.getClockTime();
            var utcOffMin  = clock.timeZoneOffset / 60;
            var localMin   = now.hour * 60 + now.min;
            var utcMin     = ((localMin - utcOffMin) % 1440 + 1440) % 1440;
            var doy        = MathUtils.getDayOfYear(now.year, now.month, now.day);

            var activeDay = 0;
            if (activity has :activeMinutesDay && activity.activeMinutesDay != null) {
                activeDay = activity.activeMinutesDay.total;
            }
            var activeGoal = 0;
            if (activity has :activeMinutesWeekGoal && activity.activeMinutesWeekGoal != null) {
                activeGoal = activity.activeMinutesWeekGoal;
            }
            var moveBar = -1;
            if (activity has :moveBarLevel && activity.moveBarLevel != null) {
                moveBar = activity.moveBarLevel;
            }
            var recovery = -1;
            if (activity has :timeToRecovery && activity.timeToRecovery != null) {
                recovery = activity.timeToRecovery;
            }
            var respiration = -1;
            if (activity has :respirationRate && activity.respirationRate != null) {
                respiration = activity.respirationRate.toNumber();
            }

            var restingHr = -1;
            var avgRestingHr = -1;
            var vo2 = -1;
            var profile = UserProfile.getProfile();
            if (profile != null) {
                if (profile has :restingHeartRate && profile.restingHeartRate != null) {
                    restingHr = profile.restingHeartRate;
                }
                if (profile has :averageRestingHeartRate
                        && profile.averageRestingHeartRate != null) {
                    avgRestingHr = profile.averageRestingHeartRate;
                }
                if (profile has :vo2maxRunning && profile.vo2maxRunning != null) {
                    vo2 = profile.vo2maxRunning;
                }
            }

            var phone = false;
            if (device has :phoneConnected && device.phoneConnected != null) {
                phone = device.phoneConnected;
            }
            var alarms = 0;
            if (device has :alarmCount && device.alarmCount != null) {
                alarms = device.alarmCount;
            }
            var dnd = false;
            if (device has :doNotDisturb && device.doNotDisturb != null) {
                dnd = device.doNotDisturb;
            }

            // Garmin weather (synced free by Garmin Connect), for the extra weather fields.
            var cc = _getGarminConditions();
            var feels = -999;
            var high = -999;
            var low = -999;
            var rain = -1;
            var windKmh = -1;
            var windDir = -1;
            var garminCond = -1;
            var place = "";
            var gHum = -1;
            if (cc != null) {
                if (cc has :feelsLikeTemperature && cc.feelsLikeTemperature != null) {
                    feels = cc.feelsLikeTemperature.toNumber();
                }
                if (cc has :highTemperature && cc.highTemperature != null) {
                    high = cc.highTemperature.toNumber();
                }
                if (cc has :lowTemperature && cc.lowTemperature != null) {
                    low = cc.lowTemperature.toNumber();
                }
                if (cc has :precipitationChance && cc.precipitationChance != null) {
                    rain = cc.precipitationChance.toNumber();
                }
                if (cc has :windSpeed && cc.windSpeed != null) {
                    windKmh = (cc.windSpeed * 3.6).toNumber();   // m/s -> km/h
                }
                if (cc has :windBearing && cc.windBearing != null) {
                    windDir = cc.windBearing.toNumber();
                }
                if (cc has :condition && cc.condition != null) {
                    garminCond = cc.condition;
                }
                if (cc has :observationLocationName && cc.observationLocationName != null) {
                    place = cc.observationLocationName;
                }
                if (cc has :relativeHumidity && cc.relativeHumidity != null) {
                    gHum = cc.relativeHumidity.toNumber();
                }
            }

            // Heart rate range and sun times change slowly: refresh every 10 minutes.
            var nowSec = Time.now().value();
            if (_slowAt == 0 || nowSec - _slowAt >= SLOW_REFRESH_SEC) {
                _refreshHeartRateRange();
                _refreshSunTimes(cc, doy, utcOffMin);
                _slowAt = nowSec;
            }
            var sunriseMin = _sunRise;
            var sunsetMin  = _sunSet;

            // Weather: phone-pushed data (WeatherFetcher) wins; otherwise fall back to the
            // watch's own Garmin weather, synced free by Garmin Connect (FREE CONSTRAINT:
            // no API key, no network call from the watch face).
            var wxTemp  = _weatherTemp;
            var wxCond  = _weatherCond;
            var wxHum   = _weatherHum;
            var wxValid = _weatherValid;
            if (!wxValid && cc != null && cc.temperature != null) {
                wxTemp  = cc.temperature.toNumber();
                wxHum   = gHum;
                wxValid = true;
            }
            if (wxHum < 0) { wxHum = gHum; }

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
                :sunsetMinutes    => sunsetMin,
                :activeMinutesDay => activeDay,
                :activeMinutesWeekGoal => activeGoal,
                :moveBarLevel     => moveBar,
                :recoveryHours    => recovery,
                :respirationRate  => respiration,
                :restingHeartRate => restingHr,
                :avgRestingHeartRate => avgRestingHr,
                :heartRateMin     => _hrMin,
                :heartRateMax     => _hrMax,
                :vo2max           => vo2,
                :phoneConnected   => phone,
                :alarmCount       => alarms,
                :doNotDisturb     => dnd,
                :feelsLike        => feels,
                :tempHigh         => high,
                :tempLow          => low,
                :rainChance       => rain,
                :windSpeedKmh     => windKmh,
                :windBearing      => windDir,
                :garminCondition  => garminCond,
                :locationName     => place,
                :utcMinutes       => utcMin,
                :dayOfYear        => doy,
                :weekNumber       => MathUtils.getIsoWeek(now.year, now.month, now.day),
                :moonPhase        => MathUtils.getMoonPhase(now.year, now.month, now.day)
            });
            _attachHeartRateZones(_slowAt == nowSec);
        } catch (ex instanceof Lang.Exception) {
            // Silent fallback: keep previous snapshot if refresh fails
        }
    }

    // Cheap per-second update for onPartialUpdate: refreshes only the seconds and the
    // live heart rate in the current snapshot, in place (no allocation, CLAUDE.md 4.1).
    // Output: true when the heart rate changed and its region needs a redraw.
    function refreshLive() as Boolean {
        if (_snapshot == null) { return false; }
        var snap = _snapshot as SensorSnapshot;
        snap.second = System.getClockTime().sec;
        try {
            var info = Activity.getActivityInfo();
            if (info != null && info.currentHeartRate != null
                    && info.currentHeartRate != snap.heartRate) {
                snap.heartRate = info.currentHeartRate as Number;
                return true;
            }
        } catch (ex instanceof Lang.Exception) {}
        return false;
    }

    // Clock only, for the always-on look while the watch sleeps: hour, minute and second
    // of the current snapshot, in place — no sensor read, no allocation.
    function refreshClock() as Void {
        if (_snapshot == null) {
            refresh();
            return;
        }
        var clock = System.getClockTime();
        var snap = _snapshot as SensorSnapshot;
        snap.hour   = clock.hour;
        snap.minute = clock.min;
        snap.second = clock.sec;
    }

    // Rebuild the whole snapshot on the next refresh(), even within the same minute (the
    // face was shown, the user turned the wrist, settings or weather changed).
    function invalidate() as Void {
        _stale = true;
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

    // Lowest and highest heart rate over the last HR_RANGE_SEC, from sensor history.
    private function _refreshHeartRateRange() as Void {
        try {
            if (Toybox has :SensorHistory && SensorHistory has :getHeartRateHistory) {
                var iter = SensorHistory.getHeartRateHistory(
                    {:period => new Time.Duration(HR_RANGE_SEC)});
                var lo = iter.getMin();
                var hi = iter.getMax();
                _hrMin = (lo != null) ? lo.toNumber() : -1;
                _hrMax = (hi != null) ? hi.toNumber() : -1;
            }
        } catch (ex instanceof Lang.Exception) {
            _hrMin = -1;
            _hrMax = -1;
        }
    }

    // The user's heart rate zones for the current sport (6 values: zone 1 minimum, then
    // the maximum of each zone), read on a slow refresh and attached to the new snapshot
    // (null when the watch gives none). Only in apps that build the :hrZones annotation.
    // Input: whether this is a slow refresh. Output: none.
    (:hrZones)
    private function _attachHeartRateZones(slow as Boolean) as Void {
        if (slow) {
            try {
                _hrZones = null;
                if (UserProfile has :getHeartRateZones && UserProfile has :getCurrentSport) {
                    var zones = UserProfile.getHeartRateZones(UserProfile.getCurrentSport());
                    _hrZones = (zones != null && zones.size() >= 6) ? zones : null;
                }
            } catch (ex instanceof Lang.Exception) {
                _hrZones = null;
            }
        }
        if (_snapshot != null) {
            (_snapshot as SensorSnapshot).heartRateZones = _hrZones;
        }
    }

    // Apps without heart rate zones (:noHrZones, e.g. Flux): nothing to read or attach.
    (:noHrZones)
    private function _attachHeartRateZones(slow as Boolean) as Void {}

    // Sunrise/sunset (local minutes) from the weather observation position, or the last
    // known GPS position. Left at -1 when no position is known yet.
    private function _refreshSunTimes(
        cc as Weather.CurrentConditions?, doy as Number, utcOffMin as Number
    ) as Void {
        try {
            var loc = null;
            if (cc != null && cc has :observationLocationPosition) {
                loc = cc.observationLocationPosition;
            }
            if (loc == null) {
                var info = Activity.getActivityInfo();
                if (info != null && info has :currentLocation) {
                    loc = info.currentLocation;
                }
            }
            if (loc == null) { return; }
            var deg = loc.toDegrees();
            var lat = deg[0].toFloat();
            var lon = deg[1].toFloat();
            if (lat == 0.0 && lon == 0.0) { return; }   // "no fix" placeholder
            _sunRise = MathUtils.getSunTime(lat, lon, doy, utcOffMin, true);
            _sunSet  = MathUtils.getSunTime(lat, lon, doy, utcOffMin, false);
        } catch (ex instanceof Lang.Exception) {
            // Keep the previous values
        }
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
