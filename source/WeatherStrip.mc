import Toybox.Graphics;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.Time;
import Toybox.Weather;

module WeatherPolicy {
    const WIND_KMH = 15.0;
    const FEELS_DELTA = 3.0;
    const HIGH_UV = 6.0;
    const NORMAL_RH = 50;
    const DRY_DELTA = 25.0;
    const HUMID_DELTA = 30.0;
    const BENCHMARKS = ["15 km/h", "3°C difference", "Index 6", "Below 25% or above 80%"];
    const HOUR = 3600;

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

    // Require three consecutive hourly predictions starting within the next hour.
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
    const TOP = 140;
    const RIGHT = 161;
    const ICON_HEIGHT = 13;

    function drawIcon(dc, x, y, rows, width) {
        for (var row = 0; row < ICON_HEIGHT; row++) {
            var bits = rows[row * 9 / ICON_HEIGHT];
            for (var col = 0; col < width; col++) {
                if ((bits & (1 << (col * 9 / width))) != 0) { dc.drawPoint(x + col, y + row); }
            }
        }
    }
}

class WeatherStrip {
    // The first four icon IDs correspond to the four selectable comparisons.
    enum { WATCH_TEMP = 4, ELEVATION, OUTSIDE, RAIN, CLEAR, PARTLY_CLOUDY, CLOUDY, SNOW, THUNDER, FOG }
    // Nine-pixel row masks, least significant bit at left.
    const ICONS = [
        [96,144,128,127,0,511,256,144,96], // wind
        [6,9,9,105,9,105,15,15,6],         // feels-like thermometer
        [0,273,273,273,273,273,169,70,0],   // UV
        [16,16,56,56,124,254,238,124,56],   // humidity
        [56,56,124,198,214,198,124,56,56],  // watch thermometer
        [0,0,32,80,88,172,278,511,0],       // elevation
        [12,18,18,18,30,30,63,63,30],       // outside thermometer
        [24,60,126,255,255,0,68,34,17],     // rain
        [16,146,56,124,365,124,56,146,16], // sun
        [8,42,28,62,28,96,240,510,510],    // sun behind cloud
        [0,0,48,120,252,510,511,254,0],    // cloud
        [24,60,126,255,255,0,146,56,146],   // snow
        [24,60,126,255,255,48,120,32,16],   // thunderstorm
        [0,0,48,120,252,0,511,0,511]       // fog
    ];
    private var priority;
    private var enabled;
    private var checkedAt;
    private var outsideText;
    private var outsideIcon;
    private var rainText;
    private var adaptiveText;
    private var adaptiveIcon;
    var current;
    var hours;
    var revision = 0;

    function initialize() { reload(); }

    function reload() {
        priority = WeatherSettings.priority();
        enabled = [];
        for (var i = 0; i < WeatherSettings.KEYS.size(); i++) {
            enabled.add(WeatherSettings.enabled(i));
        }
        checkedAt = null;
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

    function latest(history) {
        var sample = history == null ? null : history.next();
        return sample == null ? null : sample.data;
    }

    function fallback() {
        adaptiveIcon = WATCH_TEMP;
        var value = null;
        if (Toybox has :SensorHistory) {
            var options = {:period => new Time.Duration(30 * 60), :order => SensorHistory.ORDER_NEWEST_FIRST};
            if (SensorHistory has :getTemperatureHistory) {
                value = latest(SensorHistory.getTemperatureHistory(options));
            }
            if (value == null && SensorHistory has :getElevationHistory) {
                adaptiveIcon = ELEVATION;
                value = latest(SensorHistory.getElevationHistory(options));
            }
        }
        if (value == null) { adaptiveIcon = ELEVATION; }
        adaptiveText = label(value, adaptiveIcon == WATCH_TEMP ? "°" : "m");
    }

    function refresh(now) {
        current = null;
        hours = null;
        var rain = null;
        if (Toybox has :Weather) {
            if (Weather has :getCurrentConditions) { current = Weather.getCurrentConditions(); }
            if (Weather has :getHourlyForecast) {
                hours = Weather.getHourlyForecast();
                rain = WeatherPolicy.rainPeak(hours, now);
            }
        }
        rainText = label(rain, "%");
        var outside = null;
        outsideIcon = OUTSIDE;
        var chosen = null;
        if (WeatherPolicy.fresh(current, now)) {
            outside = current.temperature;
            outsideIcon = conditionIcon(current.condition);
            var values = [current.windSpeed == null ? null : current.windSpeed * 3.6,
                current.feelsLikeTemperature, current has :uvIndex ? current.uvIndex : null,
                current.relativeHumidity];
            chosen = WeatherPolicy.choose(values, outside, enabled, priority);
            if (chosen != null) {
                adaptiveIcon = chosen;
                var suffix = chosen == WeatherSettings.FEELS ? "°" : (chosen == WeatherSettings.HUMIDITY ? "%" : "");
                adaptiveText = label(values[chosen], suffix);
            }
        }
        outsideText = label(outside, "°");
        if (chosen == null) { fallback(); }
        revision++;
    }

    const LEFT = 15;
    const INSET = 10;
    const GAP = 3;
    // Reserve room for a next-day relief time or pressure with a trend arrow.
    const STATUS_WIDTH = 64;

    // Long labels have a numeric prefix followed by one unit character.
    function readingWidth(dc, text) {
        var n = text.length();
        if (n < 4) { return FaceText.width(dc, text); }
        return (n - 1) * (BoldDigits.WIDTH + 1) + FaceText.width(dc, text.substring(n - 1, n));
    }

    function availableWidth(dc, outside, rain) {
        return WeatherField.RIGHT - LEFT - 2 * (INSET + GAP) - readingWidth(dc, outside) - readingWidth(dc, rain);
    }

    function drawReading(dc, x, top, icon, text) {
        WeatherField.drawIcon(dc, x, top, ICONS[icon], INSET - 2);
        x += INSET;
        if (text.length() < 4) {
            FaceText.draw(dc, x, top, text);
            return;
        }
        for (var i = 0; i < text.length(); i++) {
            var c = text.substring(i, i + 1);
            var digit = "0123456789-".find(c);
            if (c.equals("m")) {
                // Short unit clears the circular bezel after four elevation digits.
                dc.fillRectangle(x, top + 5, 7, 2);
                for (var j = 0; j < 3; j++) { dc.fillRectangle(x + j * 3, top + 7, 2, 5); }
            } else if (digit == null) { FaceText.draw(dc, x, top, c); }
            else { BoldDigits.drawDigit(dc, x, top, digit); }
            x += BoldDigits.WIDTH + 1;
        }
    }

    function drawFields(dc, outside, rain, icon, adaptive) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        drawReading(dc, 77, 58, icon, adaptive);
        drawReading(dc, LEFT, WeatherField.TOP, outsideIcon, outside);
        var room = availableWidth(dc, outside, rain);
        var extra = room > STATUS_WIDTH ? room - STATUS_WIDTH : 0;
        if (extra > 10) { extra = 10; }
        var x = LEFT + INSET + readingWidth(dc, outside) + GAP + extra;
        drawReading(dc, x, WeatherField.TOP, RAIN, rain);
        dc.drawLine(0, 156, dc.getWidth() - 1, 156);
        return room - extra;
    }

    function draw(dc, now) {
        if (checkedAt == null || now < checkedAt || now - checkedAt >= 300) {
            refresh(now);
            checkedAt = now;
        }
        return drawFields(dc, outsideText, rainText, adaptiveIcon, adaptiveText);
    }
}
