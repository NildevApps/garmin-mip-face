import Toybox.Weather;
import Toybox.Graphics;

class Footer {
    const CENTER = 88;
    const TOP = WeatherField.TOP;
    const INSET = 9;
    const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    const PRESSURE = "07e0810810990a508108108107e";
    private var pressureData;
    private var alertEnabled;
    private var mode;
    private var priority;
    private var format;
    private var fallback;
    const FORECAST_INTERVAL = 10 * 60;
    private var checkedAt;
    private var windAt;
    private var rainAt;

    function initialize() {
        pressureData = new PressureData();
        reload();
    }

    function reload() {
        alertEnabled = Toybox.Application.Properties.getValue("pressureAlert");
        mode = FooterSettings.selected(0);
        priority = FooterSettings.selected(1);
        format = FooterSettings.selected(2);
        fallback = FooterSettings.selected(3);
    }

    function dateText(clock) {
        return DAYS[clock.day_of_week - 1] + " " + clock.day.format("%02d") + "/" + clock.month.format("%02d");
    }

    function forecast() {
        return Toybox has :Weather && Weather has :getHourlyForecast
            ? Weather.getHourlyForecast() : null;
    }

    function update(stamp, weather) {
        if (!weather.windy) { windAt = null; }
        if (!weather.raining) { rainAt = null; }
        var reliefNeeded = mode == 0 && (weather.windy || weather.raining);
        if (!reliefNeeded && !weather.needsRainForecast) { return; }
        if (checkedAt != null && stamp >= checkedAt && stamp - checkedAt < FORECAST_INTERVAL) { return; }
        checkedAt = stamp;
        // Garmin supplies the entire array. Keep it local and stop each
        // search at the first pair of consecutive calm hours.
        var hours = forecast();
        if (weather.needsRainForecast) { weather.setForecastRain(WeatherPolicy.rainPeak(hours, stamp)); }
        if (reliefNeeded && weather.windy) { windAt = ReliefPolicy.estimate(hours, stamp, ReliefPolicy.WIND); }
        if (reliefNeeded && weather.raining) { rainAt = ReliefPolicy.estimate(hours, stamp, ReliefPolicy.RAIN); }
    }

    function alert(stamp) {
        pressureData.update(stamp);
        return pressureData.alert(alertEnabled);
    }

    function fieldWidth(text) { return INSET + BoldDigits.width(text); }

    function drawDate(dc, clock) {
        var text = dateText(clock);
        FaceText.draw(dc, CENTER - FaceText.width(dc, text) / 2, 160, text);
    }

    function drawRelief(dc, weather, x, kind, text) {
        var icon = kind == ReliefPolicy.WIND ? WeatherSettings.WIND : WeatherStrip.RAIN;
        WeatherField.drawIcon(dc, x, TOP, weather.glyph(icon), INSET - 2);
        BoldDigits.draw(dc, x + INSET, TOP, text);
    }

    function relief(dc, stamp, weather, room) {
        if (!weather.windy && !weather.raining) { return 0; }
        var wind = windAt != null && windAt > stamp;
        var rain = rainAt != null && rainAt > stamp;
        if (wind && rain) {
            var w = ReliefPolicy.countdown(windAt, stamp);
            var r = ReliefPolicy.countdown(rainAt, stamp);
            var width = fieldWidth(w) + fieldWidth(r) + 3;
            if (width <= room) {
                var x = WeatherField.RIGHT - width;
                drawRelief(dc, weather, x, ReliefPolicy.WIND, w);
                x += fieldWidth(w);
                dc.fillRectangle(x + 1, TOP, 1, WeatherField.ICON_HEIGHT);
                drawRelief(dc, weather, x + 3, ReliefPolicy.RAIN, r);
                return width;
            }
        }
        var kind = priority;
        if (wind != rain) {
            kind = wind ? ReliefPolicy.WIND : ReliefPolicy.RAIN;
        } else if (weather.windy != weather.raining) {
            kind = weather.windy ? ReliefPolicy.WIND : ReliefPolicy.RAIN;
        }
        var stampAt = kind == ReliefPolicy.WIND ? windAt : rainAt;
        var label = format == 1 ? ReliefPolicy.countdown(stampAt, stamp) : ReliefPolicy.clockText(stampAt, stamp);
        drawRelief(dc, weather, WeatherField.RIGHT - fieldWidth(label), kind, label);
        return fieldWidth(label);
    }

    function drawTrend(dc, x, y, trend) {
        dc.drawLine(x, y + trend * 4, x + 8, y - trend * 4);
        var endY = y - trend * 4;
        if (trend == 0) {
            dc.drawLine(x + 4, y - 4, x + 8, y);
            dc.drawLine(x + 4, y + 4, x + 8, y);
            return;
        }
        dc.drawLine(x + 4, endY, x + 8, endY);
        dc.drawLine(x + 8, endY, x + 8, endY + trend * 4);
    }

    function drawStatus(dc, stamp, weather, room) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (mode == 0) {
            var used = relief(dc, stamp, weather, room);
            if (used > 0) { return used; }
        }
        var useElevation = mode == 2 || (mode == 0 && fallback == 1);
        var label = useElevation ? pressureData.elevationText() : pressureData.pressureText();
        var trend = useElevation ? null : pressureData.trend;
        if (fieldWidth(label) + 11 > room) { trend = null; }
        var width = fieldWidth(label) + (trend == null ? 0 : 11);
        var x = WeatherField.RIGHT - width;
        var icon = useElevation ? weather.glyph(WeatherStrip.ELEVATION) : PRESSURE;
        WeatherField.drawIcon(dc, x, TOP, icon, INSET - 2);
        BoldDigits.draw(dc, x + INSET, TOP, label);
        if (trend != null) { drawTrend(dc, x + fieldWidth(label) + 2, TOP + 6, trend); }
        return width;
    }
}
