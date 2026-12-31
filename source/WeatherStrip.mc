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

class WeatherStrip {
    // The first four icon IDs correspond to the four selectable comparisons.
    enum { WATCH_TEMP = 4, ELEVATION, OUTSIDE, RAIN }
    // Nine-pixel row masks, least significant bit at left.
    const ICONS = [
        [96,144,128,127,0,511,256,144,96], // wind
        [6,9,9,105,9,105,15,15,6],         // feels-like thermometer
        [0,273,273,273,273,273,169,70,0],   // UV
        [16,16,56,56,124,254,238,124,56],   // humidity
        [56,56,124,198,214,198,124,56,56],  // watch thermometer
        [0,0,32,80,88,172,278,511,0],       // elevation
        [12,18,18,18,30,30,63,63,30],       // outside thermometer
        [24,60,126,255,255,0,68,34,17]      // rain
    ];
    private var priority;
    private var enabled;
    private var checkedAt;
    private var outsideText;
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
        var chosen = null;
        if (WeatherPolicy.fresh(current, now)) {
            outside = current.temperature;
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

    function drawField(dc, center, icon, text) {
        var x = center - (11 + BoldDigits.width(text, 1)) / 2;
        var y = 135;
        drawIcon(dc, x, y, icon);
        BoldDigits.draw(dc, x + 11, y, text, 1);
    }

    function drawIcon(dc, x, y, icon) {
        var rows = ICONS[icon];
        for (var row = 0; row < rows.size(); row++) {
            for (var col = 0; col < 9; col++) {
                if ((rows[row] & (1 << col)) != 0) { dc.drawPoint(x + col, y + row); }
            }
        }
    }

    function draw(dc, now) {
        if (checkedAt == null || now < checkedAt || now - checkedAt >= 300) {
            refresh(now);
            checkedAt = now;
        }
        drawField(dc, 44, OUTSIDE, outsideText);
        drawField(dc, 85, RAIN, rainText);
        drawField(dc, 130, adaptiveIcon, adaptiveText);
        dc.drawLine(40, 147, 135, 147);
    }
}
