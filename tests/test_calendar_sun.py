"""
Tests for the calendar and sunrise/sunset math in MathUtils.mc:
getDayOfYear, getIsoWeek and getSunTime. The helpers below mirror the Monkey C
code line by line, and are checked against Python's datetime and known sun times.

Reference: source/utils/MathUtils.mc
"""
import datetime
import math

import pytest

from test_math_utils import _to_julian_day

CUMULATIVE = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]


def _is_leap(year):
    return (year % 4 == 0 and year % 100 != 0) or year % 400 == 0


def get_day_of_year(year, month, day):
    doy = CUMULATIVE[min(max(month, 1), 12) - 1] + day
    if month > 2 and _is_leap(year):
        doy += 1
    return doy


def _iso_weekday(year, month, day):
    return int(_to_julian_day(year, month, day)) % 7 + 1


def _iso_weeks_in_year(year):
    jan1 = _iso_weekday(year, 1, 1)
    return 53 if jan1 == 4 or (jan1 == 3 and _is_leap(year)) else 52


def get_iso_week(year, month, day):
    doy = get_day_of_year(year, month, day)
    week = (doy - _iso_weekday(year, month, day) + 10) // 7
    if week < 1:
        return _iso_weeks_in_year(year - 1)
    if week > _iso_weeks_in_year(year):
        return 1
    return week


def _wrap(v, r):
    while v < 0:
        v += r
    while v >= r:
        v -= r
    return v


def get_sun_time(lat, lon, doy, utc_offset_min, is_sunrise):
    rad = math.pi / 180
    lng_hour = lon / 15
    t = doy + ((6.0 if is_sunrise else 18.0) - lng_hour) / 24
    m = 0.9856 * t - 3.289
    l = _wrap(m + 1.916 * math.sin(m * rad) + 0.020 * math.sin(2 * m * rad) + 282.634, 360)
    ra = _wrap(math.atan(0.91764 * math.tan(l * rad)) / rad, 360)
    ra = ra + (math.floor(l / 90) * 90 - math.floor(ra / 90) * 90)
    ra /= 15
    sin_dec = 0.39782 * math.sin(l * rad)
    cos_dec = math.cos(math.asin(sin_dec))
    cos_h = (math.cos(90.833 * rad) - sin_dec * math.sin(lat * rad)) / (cos_dec * math.cos(lat * rad))
    if cos_h > 1 or cos_h < -1:
        return -1
    h = math.acos(cos_h) / rad
    if is_sunrise:
        h = 360 - h
    h /= 15
    local_t = h + ra - 0.06571 * t - 6.622
    ut = _wrap(local_t - lng_hour, 24)
    minutes = int(ut * 60) + utc_offset_min
    return ((minutes % 1440) + 1440) % 1440


# ---------------------------------------------------------------------------

def _all_days(start, end):
    d = start
    while d <= end:
        yield d
        d += datetime.timedelta(days=1)


def test_iso_weekday_matches_datetime():
    for d in _all_days(datetime.date(2023, 12, 20), datetime.date(2024, 1, 20)):
        assert _iso_weekday(d.year, d.month, d.day) == d.isoweekday(), d


def test_day_of_year_matches_datetime_for_every_day():
    for d in _all_days(datetime.date(2023, 1, 1), datetime.date(2028, 12, 31)):
        assert get_day_of_year(d.year, d.month, d.day) == d.timetuple().tm_yday, d


def test_iso_week_matches_datetime_for_every_day():
    # 2020 and 2026 have 53 ISO weeks; year boundaries are the tricky part.
    for d in _all_days(datetime.date(2019, 12, 1), datetime.date(2028, 1, 31)):
        assert get_iso_week(d.year, d.month, d.day) == d.isocalendar()[1], d


@pytest.mark.parametrize(
    "name,lat,lon,offset,date,rise,set_",
    [
        # Reference times (timeanddate.com), within a few minutes.
        ("Hanoi", 21.03, 105.85, 420, (2026, 12, 4), 6 * 60 + 23, 17 * 60 + 15),
        ("Ho Chi Minh City", 10.82, 106.63, 420, (2026, 6, 21), 5 * 60 + 31, 18 * 60 + 13),
        ("London", 51.51, -0.13, 0, (2026, 12, 4), 7 * 60 + 47, 15 * 60 + 53),
        ("Sydney", -33.87, 151.21, 660, (2026, 12, 4), 5 * 60 + 39, 19 * 60 + 52),
    ],
)
def test_sun_times_close_to_reference(name, lat, lon, offset, date, rise, set_):
    doy = get_day_of_year(*date)
    got_rise = get_sun_time(lat, lon, doy, offset, True)
    got_set = get_sun_time(lat, lon, doy, offset, False)
    assert abs(got_rise - rise) <= 5, (name, got_rise, rise)
    assert abs(got_set - set_) <= 5, (name, got_set, set_)


def test_polar_night_has_no_sunrise():
    doy = get_day_of_year(2026, 12, 21)
    assert get_sun_time(78.22, 15.65, doy, 60, True) == -1   # Svalbard
