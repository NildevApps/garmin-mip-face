import Toybox.Math;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.Position;

module SkyTime {
    const MINUTES_PER_HOUR = 60;
    const MINUTES_PER_DAY = 24 * MINUTES_PER_HOUR;
    const SECONDS_PER_MINUTE = 60;
    const SECONDS_PER_DAY = MINUTES_PER_DAY * SECONDS_PER_MINUTE;
}

class SkyData {
    const J2000_SECONDS = 946728000; // 2000-01-01 noon UTC
    const DEGREES_PER_TURN = 360.0;
    // At the current 11 px radius the terminator moves under a pixel in six hours.
    const MOON_INTERVAL = SkyTime.SECONDS_PER_DAY / 4;
    const LOCATION_INTERVAL = 30 * SkyTime.SECONDS_PER_MINUTE;
    const RETRY_INTERVAL = 5 * SkyTime.SECONDS_PER_MINUTE;
    const MOVE_DEGREES = 0.01;

    var rise;
    var setting;
    var tomorrow;
    var phase;
    var minute;
    var riseMinute;
    var setMinute;
    var eventMinute;
    var isSunset = false;
    private var coordinates;
    private var nextCheck = 0;
    private var nextMoon = 0;
    private var midnight;
    private var event;
    private var lastStamp = 0;

    function initialize() {}

    // Four-term phase approximation, Davis Weather Parameter Manual, p. 23.
    // Angles are degrees at J2000 plus degrees per day. Use UTC throughout.
    function moonPhase(seconds) {
        var days = (seconds - J2000_SECONDS).toFloat() / SkyTime.SECONDS_PER_DAY;
        var radians = Math.PI / 180.0;
        var elongation = 297.8501921 + 12.19074911 * days;
        var lunar = (134.9633964 + 13.06499295 * days) * radians;
        var solar = (357.52911 + 0.985600281 * days) * radians;
        var twice = 2 * elongation * radians;
        var corrected = elongation + 6.289 * Math.sin(lunar) - 2.1 * Math.sin(solar)
            + 1.274 * Math.sin(twice - lunar) + 0.658 * Math.sin(twice);
        var cycles = corrected / DEGREES_PER_TURN;
        return cycles - Math.floor(cycles);
    }

    function minutes(moment) {
        if (moment == null) { return null; }
        var t = Gregorian.info(moment, Time.FORMAT_SHORT);
        return t.hour * SkyTime.MINUTES_PER_HOUR + t.min;
    }

    // Read existing fixes only. Never start location events or request a sync.
    function cachedLocation() {
        if (Toybox has :Position && Position has :getInfo) {
            var info = Position.getInfo();
            if (info != null && info.position != null && info.accuracy != Position.QUALITY_NOT_AVAILABLE) {
                return info.position;
            }
        }
        if (Weather has :getCurrentConditions) {
            var weather = Weather.getCurrentConditions();
            if (weather != null && weather has :observationLocationPosition) {
                return weather.observationLocationPosition;
            }
        }
        return null;
    }

    function refreshSun(stamp, force) {
        nextCheck = stamp + LOCATION_INTERVAL;
        if (!(Toybox has :Weather) || !(Weather has :getSunrise) ||
            !(Weather has :getSunset)) { return false; }
        var fix = cachedLocation();
        if (fix == null) {
            nextCheck = stamp + RETRY_INTERVAL;
            if (coordinates == null) { return false; }
            coordinates = null;
            rise = null;
            setting = null;
            tomorrow = null;
        } else {
            var point = fix.toDegrees();
            if (!force && coordinates != null &&
                (coordinates[0] - point[0]).abs() < MOVE_DEGREES &&
                (coordinates[1] - point[1]).abs() < MOVE_DEGREES) {
                return false;
            }
            coordinates = point;
            var noon = new Time.Moment(midnight + SkyTime.SECONDS_PER_DAY / 2);
            rise = Weather.getSunrise(fix, noon);
            setting = Weather.getSunset(fix, noon);
            tomorrow = Weather.getSunrise(fix, noon.add(new Time.Duration(SkyTime.SECONDS_PER_DAY)));
        }
        riseMinute = minutes(rise);
        setMinute = minutes(setting);
        return true;
    }

    function consider(candidate, stamp, down) {
        if (candidate != null && candidate.value() > stamp &&
            (event == null || candidate.value() < event.value())) {
            event = candidate;
            isSunset = down;
        }
    }

    // Return true only when the cached sky layer needs repainting.
    function update(stamp, clock) {
        minute = clock.hour * SkyTime.MINUTES_PER_HOUR + clock.min;
        // Local midnight in UTC seconds changes at rollover and offset changes.
        var day = stamp - minute * SkyTime.SECONDS_PER_MINUTE - clock.sec;
        var reset = stamp < lastStamp;
        var force = reset || day != midnight;
        lastStamp = stamp;
        midnight = day;
        var dirty = false;
        if (reset || stamp >= nextMoon) {
            phase = moonPhase(stamp);
            nextMoon = stamp + MOON_INTERVAL;
            dirty = true;
        }
        if (force || stamp >= nextCheck) {
            force = refreshSun(stamp, force) || force;
        }
        if (force || (event != null && stamp >= event.value())) {
            event = null;
            consider(rise, stamp, false);
            consider(setting, stamp, true);
            consider(tomorrow, stamp, false);
            eventMinute = minutes(event);
            dirty = true;
        }
        return dirty;
    }
}
