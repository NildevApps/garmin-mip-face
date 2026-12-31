import Toybox.Math;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

module ReliefPolicy {
    enum { WIND, RAIN }
    const WIND_RELIEF = 12.0;
    const RAIN_RELIEF = 30;

    // Null means the condition cannot establish whether it is raining.
    function rainy(condition) {
        if (condition == null || condition == Weather.CONDITION_UNKNOWN ||
            condition == Weather.CONDITION_UNKNOWN_PRECIPITATION) { return null; }
        switch (condition) {
            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_DRIZZLE:
            case Weather.CONDITION_FREEZING_RAIN:
            case Weather.CONDITION_RAIN_SNOW:
            case Weather.CONDITION_LIGHT_RAIN_SNOW:
            case Weather.CONDITION_HEAVY_RAIN_SNOW:
            case Weather.CONDITION_WINTRY_MIX:
            case Weather.CONDITION_SCATTERED_SHOWERS:
            case Weather.CONDITION_LIGHT_SHOWERS:
            case Weather.CONDITION_SHOWERS:
            case Weather.CONDITION_HEAVY_SHOWERS:
            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_TROPICAL_STORM:
            case Weather.CONDITION_HURRICANE:
                return true;
        }
        return false;
    }

    function windBelow(speed, threshold) {
        return speed != null && speed >= 0 && speed < threshold / 3.6;
    }

    function active(current, kind) {
        if (kind == WIND) {
            return current.windSpeed != null && current.windSpeed >= WeatherPolicy.WIND_KMH / 3.6;
        }
        return rainy(current.condition) == true;
    }

    function qualifies(hour, kind) {
        if (kind == WIND) { return windBelow(hour.windSpeed, WIND_RELIEF); }
        return rainy(hour.condition) == false && WeatherPolicy.percent(hour.precipitationChance)
            && hour.precipitationChance < RAIN_RELIEF;
    }

    function estimate(hours, now, kind) {
        if (hours == null) { return null; }
        var previous = -1;
        for (var i = 0; i < hours.size(); i++) {
            var hour = hours[i];
            if (hour == null || hour.forecastTime == null) { previous = -1; continue; }
            var stamp = hour.forecastTime.value();
            if (stamp <= now || !qualifies(hour, kind)) { previous = -1; continue; }
            if (previous >= 0 && stamp == previous + WeatherPolicy.HOUR) { return previous; }
            previous = stamp;
        }
        return null;
    }

    function countdown(stamp, now) {
        if (stamp == null || stamp <= now) { return "--"; }
        return Math.ceil((stamp - now).toFloat() / WeatherPolicy.HOUR).format("%d") + "h";
    }

    function clockText(stamp, now) {
        if (stamp == null || stamp <= now) { return "--"; }
        var local = Gregorian.info(new Time.Moment(stamp), Time.FORMAT_SHORT);
        var today = Gregorian.info(new Time.Moment(now), Time.FORMAT_SHORT);
        var later = local.year != today.year || local.month != today.month || local.day != today.day;
        return local.hour.format("%02d") + ":" + local.min.format("%02d") + (later ? "+" : "");
    }
}
