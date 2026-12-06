// Purpose: The Minimal face's caption of each data field ("HR", "STEPS", "BATT"), shown
// under the stats pill. Face UI text: other faces label fields their own way (icons).
// CLAUDE.md ref: Section 2.1 — stateless lookup, no state.

import Toybox.Lang;

class MinimalCaptions {

    // Short upper-case caption of a field ("HR", "STEPS", "BATT"), "" for FIELD_NONE.
    // Only A-Z, 0-9 and spaces. Input: field id. Output: caption.
    static function get(fieldId as Number) as String {
        switch (fieldId) {
            case FIELD_STEPS:         return "STEPS";
            case FIELD_STEPS_GOAL:    return "GOAL";
            case FIELD_DISTANCE:      return "KM";
            case FIELD_HEART_RATE:    return "HR";
            case FIELD_RESTING_HR:    return "REST HR";
            case FIELD_AVG_RESTING_HR: return "AVG HR";
            case FIELD_HR_MIN:        return "MIN HR";
            case FIELD_HR_MAX:        return "MAX HR";
            case FIELD_CALORIES:      return "KCAL";
            case FIELD_BATTERY:       return "BATT";
            case FIELD_BATTERY_DAYS:  return "DAYS";
            case FIELD_BODY_BATTERY:  return "BODY";
            case FIELD_NOTIFICATIONS: return "MSGS";
            case FIELD_SUNRISE:       return "RISE";
            case FIELD_SUNSET:        return "SET";
            case FIELD_SUN_NEXT:      return "SUN";
            case FIELD_FLOORS:        return "FLOORS";
            case FIELD_ACTIVE_MIN:    return "ACTIVE";
            case FIELD_ACTIVE_DAY:    return "TODAY";
            case FIELD_ACTIVE_GOAL:   return "WEEK";
            case FIELD_RECOVERY:      return "RECOV";
            case FIELD_MOVE_BAR:      return "MOVE";
            case FIELD_STRESS:        return "STRESS";
            case FIELD_RESPIRATION:   return "RESP";
            case FIELD_VO2MAX:        return "VO2";
            case FIELD_SPO2:          return "SPO2";
            case FIELD_HUMIDITY:      return "HUM";
            case FIELD_RAIN_CHANCE:   return "RAIN";
            case FIELD_FEELS_LIKE:    return "FEELS";
            case FIELD_HIGH_LOW:      return "HI LO";
            case FIELD_WIND:          return "WIND";
            case FIELD_CONDITION:     return "SKY";
            case FIELD_PHONE:         return "PHONE";
            case FIELD_ALARMS:        return "ALARMS";
            case FIELD_DND:           return "DND";
            case FIELD_MOON:          return "MOON";
            case FIELD_SECOND_TIME:   return "TZ2";
            case FIELD_WEEK_NUMBER:   return "WEEK";
            case FIELD_DAY_OF_YEAR:   return "DAY";
            case FIELD_CITY:          return "CITY";
        }
        return "";
    }
}
