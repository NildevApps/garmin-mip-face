import Toybox.Application;
import Toybox.Graphics;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.Time;
import Toybox.Weather;

module WeatherPolicy {
    const CACHE_KEY = "weatherObservationV1";
    const WIND_KMH = 15.0;
    const FEELS_DELTA = 3.0;
    const HIGH_UV = 6.0;
    const NORMAL_RH = 50;
    const DRY_DELTA = 25.0;
    const HUMID_DELTA = 30.0;
    const BENCHMARKS = ["15 km/h", "3°C difference", "Index 6", "Below 25% or above 80%"];
    const HOUR = 3600;
    const MAX_AGE = 24 * HOUR;

    function percent(value) {
        return value != null && value >= 0 && value <= 100;
    }

    function fresh(current, now) {
        if (current == null || current.observationTime == null) { return false; }
        var age = now - current.observationTime.value();
        return age >= 0 && age <= 90 * 60;
    }

    // Readings are in display units. Only enabled comparisons are evaluated.
    function choose(values, outside, enabled, priority) {
        var best = null;
        var highest = 0.0;
        for (var i = 0; i < values.size(); i++) {
            var value = values[i];
            if (!enabled[i] || value == null) { continue; }
            var score;
            switch (i) {
                case WeatherSettings.WIND: score = value / WIND_KMH; break;
                case WeatherSettings.FEELS:
                    if (outside == null) { continue; }
                    score = (value - outside).abs() / FEELS_DELTA;
                    break;
                case WeatherSettings.UV: score = value / HIGH_UV; break;
                default:
                    if (!percent(value)) { continue; }
                    var delta = value - NORMAL_RH;
                    score = delta.abs() / (delta < 0 ? DRY_DELTA : HUMID_DELTA);
            }
            if (score < 1) { continue; }
            if (i == priority) { return i; }
            if (score > highest) {
                best = i;
                highest = score;
            }
        }
        return best;
    }

    function rainChance(current) {
        var chance = current != null && current has :precipitationChance
            ? current.precipitationChance : null;
        return percent(chance) ? chance : null;
    }

    // Garmin can supply cached conditions without an observation timestamp.
    // Keep them visible, but distinguish them from fresh observations.
    function displayable(current, now) {
        return current != null && (current.observationTime == null ||
            now - current.observationTime.value() <= MAX_AGE);
    }

    function rainPeak(hours, now) {
        if (hours == null) { return null; }
        var first = null;
        var count = 0;
        var peak = 0;
        for (var i = 0; i < hours.size(); i++) {
            var hour = hours[i];
            if (hour == null || hour.forecastTime == null) { continue; }
            var stamp = hour.forecastTime.value();
            if (stamp < now) { continue; }
            if (first == null) {
                if (stamp >= now + HOUR) { return null; }
                first = stamp;
            }
            if (stamp != first + count * HOUR || !percent(hour.precipitationChance)) { return null; }
            if (hour.precipitationChance > peak) { peak = hour.precipitationChance; }
            count++;
            if (count == 3) { return peak; }
        }
        return null;
    }
}

module WeatherField {
    const TOP = 144;
    const RIGHT = 158;
    const ICON_HEIGHT = 13;

    function drawIcon(dc, x, y, rows, width) {
        for (var row = 0; row < ICON_HEIGHT; row++) {
            var pos = 3 * (row * 9 / ICON_HEIGHT);
            var bits = rows.substring(pos, pos + 3).toNumberWithBase(16);
            for (var col = 0; col < width; col++) {
                if ((bits & (1 << (col * 9 / width))) != 0) { dc.drawPoint(x + col, y + row); }
            }
        }
    }
}

class WeatherStrip {

    private var savedAt;
    // The first four icon IDs correspond to the four selectable comparisons.
    enum { WATCH_TEMP = 4, ELEVATION, OUTSIDE, RAIN, CLEAR, PARTLY_CLOUDY, CLOUDY, SNOW, THUNDER, FOG }
    // Nine-pixel row masks, least significant bit at left.
    function glyph(id) {
        var icons = Toybox.WatchUi.loadResource(Rez.Strings.WeatherIcons);
        return icons.substring(id * 27, id * 27 + 27);
    }
    private var priority;
    private var normal;
    private var enabled;
    private var checkedAt;
    private var outsideText;
    private var outsideIcon;
    private var rainText;
    private var adaptiveText;
    private var adaptiveIcon;
    var windy = false;
    var raining = false;
    private var freshUntil;
    private var stale = false;
    var needsRainForecast = true;
    private var forecastRain;

    function initialize() { reload(); }

    function reset() {
        checkedAt = null;
        forecastRain = null;
    }

    function reload() {
        var nextPriority = WeatherSettings.priority();
        var nextNormal = WeatherSettings.normalReading();
        if (priority != nextPriority || normal != nextNormal) { checkedAt = null; }
        priority = nextPriority;
        normal = nextNormal;
        if (enabled == null) { enabled = new [WeatherSettings.KEYS.size()]; }
        for (var i = 0; i < enabled.size(); i++) {
            var value = WeatherSettings.enabled(i);
            if (enabled[i] != value) { checkedAt = null; }
            enabled[i] = value;
        }
    }

    function label(value, suffix) {
        return value == null ? "--" : Math.round(value).format("%d") + suffix;
    }

    function conditionIcon(condition) {
        switch (condition) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_FAIR:
            case Weather.CONDITION_MOSTLY_CLEAR:
                return CLEAR;
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_THIN_CLOUDS:
                return PARTLY_CLOUDY;
            case Weather.CONDITION_CLOUDY:
            case Weather.CONDITION_MOSTLY_CLOUDY:
                return CLOUDY;
            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_CHANCE_OF_THUNDERSTORMS:
                return THUNDER;
            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
            case Weather.CONDITION_FLURRIES:
            case Weather.CONDITION_CHANCE_OF_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW:
            case Weather.CONDITION_ICE:
            case Weather.CONDITION_ICE_SNOW:
            case Weather.CONDITION_HAIL:
            case Weather.CONDITION_SLEET:
            case Weather.CONDITION_WINTRY_MIX:
            case Weather.CONDITION_RAIN_SNOW:
            case Weather.CONDITION_LIGHT_RAIN_SNOW:
            case Weather.CONDITION_HEAVY_RAIN_SNOW:
            case Weather.CONDITION_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW:
                return SNOW;
            case Weather.CONDITION_FOG:
            case Weather.CONDITION_MIST:
            case Weather.CONDITION_HAZE:
            case Weather.CONDITION_HAZY:
            case Weather.CONDITION_SMOKE:
            case Weather.CONDITION_DUST:
            case Weather.CONDITION_SAND:
            case Weather.CONDITION_SANDSTORM:
            case Weather.CONDITION_VOLCANIC_ASH:
                return FOG;
            case Weather.CONDITION_WINDY:
            case Weather.CONDITION_SQUALL:
            case Weather.CONDITION_TORNADO:
                return WeatherSettings.WIND;
            case Weather.CONDITION_CHANCE_OF_SHOWERS:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN:
                return RAIN;
        }
        return ReliefPolicy.rainy(condition) == true ? RAIN : OUTSIDE;
    }

    function watchTemperature() {
        if (Toybox has :SensorHistory && SensorHistory has :getTemperatureHistory) {
            var history = SensorHistory.getTemperatureHistory({
                :period => new Time.Duration(30 * 60), :order => SensorHistory.ORDER_NEWEST_FIRST});
            var sample = history == null ? null : history.next();
            if (sample != null) { return sample.data; }
        }
        return null;
    }

    function refresh(now, current) {
        windy = false;
        raining = false;
        freshUntil = null;
        var rain = null;
        var outside = null;
        outsideIcon = OUTSIDE;
        var values = null;
        var chosen = null;
        var usable = WeatherPolicy.displayable(current, now);
        var cached = null;
        if (!usable || (current.temperature == null && current.windSpeed == null &&
            current.condition == null && WeatherPolicy.rainChance(current) == null)) {
            cached = Application.Storage.getValue(WeatherPolicy.CACHE_KEY);
        }
        if (cached instanceof Toybox.Lang.Array && cached.size() == 5 &&
            cached[0] <= now && now - cached[0] <= WeatherPolicy.MAX_AGE) {
            stale = true;
            outside = cached[1];
            outsideIcon = cached[2];
            rain = cached[3];
            values = cached[4] as Toybox.Lang.Array;
        } else if (usable) {
            stale = !WeatherPolicy.fresh(current, now);
            if (!stale) {
                freshUntil = current.observationTime.value() + 90 * 60;
                windy = ReliefPolicy.active(current, ReliefPolicy.WIND);
                raining = ReliefPolicy.active(current, ReliefPolicy.RAIN);
            }
            rain = WeatherPolicy.rainChance(current);
            outside = current.temperature;
            outsideIcon = conditionIcon(current.condition);
            values = [current.windSpeed == null ? null : current.windSpeed * 3.6,
                current.feelsLikeTemperature, current has :uvIndex ? current.uvIndex : null,
                current.relativeHumidity];
            if (!stale) { chosen = WeatherPolicy.choose(values, outside, enabled, priority); }
            if (outside != null && current.observationTime != null) {
                var stamp = current.observationTime.value();
                if (stamp <= now && stamp != savedAt) {
                    savedAt = stamp;
                    Application.Storage.setValue(WeatherPolicy.CACHE_KEY, [stamp, outside, outsideIcon, rain, values]);
                }
            }
        } else {
            stale = true;
        }
        needsRainForecast = rain == null;
        rainText = label(rain, "%");
        outsideText = label(outside, "°");
        adaptiveIcon = chosen == null ? normal : chosen;
        var value = adaptiveIcon == WATCH_TEMP ? watchTemperature()
            : (values == null ? null : values[adaptiveIcon]);
        var suffix = adaptiveIcon == WATCH_TEMP || adaptiveIcon == WeatherSettings.FEELS
            ? "°" : (adaptiveIcon == WeatherSettings.HUMIDITY ? "%" : "");
        adaptiveText = label(value, suffix);
    }

    function setForecastRain(value) { forecastRain = label(value, "%"); }

    // Keep the lower corners inside the curved bezel at y=156.
    const LEFT = 18;
    const INSET = 9;
    const GAP = 1;

    function availableWidth(outside, rain, adaptive) {
        return WeatherField.RIGHT - LEFT - 3 * (INSET + GAP)
            - BoldDigits.width(outside) - BoldDigits.width(rain) - BoldDigits.width(adaptive);
    }

    function drawReading(dc, x, icon, text) {
        WeatherField.drawIcon(dc, x, WeatherField.TOP, glyph(icon), INSET - 1);
        BoldDigits.draw(dc, x + INSET, WeatherField.TOP, text);
        return x + INSET + BoldDigits.width(text);
    }

    function drawFields(dc, outside, rain, icon, adaptive, extra) {
        dc.setColor(FaceTheme.foreground, Graphics.COLOR_TRANSPARENT);
        var x = drawReading(dc, LEFT, outsideIcon, outside);
        x = drawReading(dc, x + GAP + extra, RAIN, rain);
        if (adaptive != null) { drawReading(dc, x + GAP + extra, icon, adaptive); }
    }

    function update(now) {
        var interval = stale ? 60 : 5 * 60;
        if (checkedAt == null || now < checkedAt || now - checkedAt >= interval ||
            (freshUntil != null && now > freshUntil)) {
            var current = Toybox has :Weather && Weather has :getCurrentConditions
                ? Weather.getCurrentConditions() : null;
            refresh(now, current);
            checkedAt = now;
        }
    }

    function draw(dc, now, status) {
        var rain = needsRainForecast && forecastRain != null ? forecastRain : rainText;
        var room = availableWidth(outsideText, rain, adaptiveText);
        var used = status.drawStatus(dc, now, self, room);
        if (used > room) {
            // Give both countdowns the adaptive slot when five readings won't fit.
            room += INSET + GAP + BoldDigits.width(adaptiveText);
            drawFields(dc, outsideText, rain, adaptiveIcon, null, (room - used) / 2);
        } else {
            drawFields(dc, outsideText, rain, adaptiveIcon, adaptiveText, (room - used) / 3);
        }
        if (stale && !outsideText.equals("--")) {
            // Dotted underline marks cached or undated outside conditions.
            for (var x = LEFT + 2; x < LEFT + INSET + BoldDigits.width(outsideText); x += 3) {
                dc.drawPoint(x, WeatherField.TOP + WeatherField.ICON_HEIGHT + 1);
            }
        }
    }
}
