import Toybox.Weather;
import Toybox.Graphics;

class Footer {
    const CENTER = 88;
    const TOP = WeatherField.TOP;
    const INSET = 11;
    const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    const PRESSURE = [126,129,129,153,165,129,129,129,126];
    private var pressureData;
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

    function fieldWidth(dc, text) { return INSET + FaceText.width(dc, text); }

    function drawDate(dc, clock) {
        var text = dateText(clock);
        FaceText.draw(dc, CENTER - FaceText.width(dc, text) / 2, 160, text);
    }

    function drawRelief(dc, weather, x, kind, text) {
        var icon = kind == ReliefPolicy.WIND ? WeatherSettings.WIND : WeatherStrip.RAIN;
        WeatherField.drawIcon(dc, x, TOP, weather.ICONS[icon], INSET - 2);
        FaceText.draw(dc, x + INSET, TOP, text);
    }

    function relief(dc, stamp, weather, room) {
        if (!weather.windy && !weather.raining) { return false; }
        var wind = windAt != null && windAt > stamp;
        var rain = rainAt != null && rainAt > stamp;
        if (wind && rain) {
            var w = ReliefPolicy.countdown(windAt, stamp);
            var r = ReliefPolicy.countdown(rainAt, stamp);
            var width = fieldWidth(dc, w) + fieldWidth(dc, r) + 3;
            if (width <= room) {
                var x = WeatherField.RIGHT - width;
                drawRelief(dc, weather, x, ReliefPolicy.WIND, w);
                x += fieldWidth(dc, w);
                dc.fillRectangle(x + 1, TOP, 1, WeatherField.ICON_HEIGHT);
                drawRelief(dc, weather, x + 3, ReliefPolicy.RAIN, r);
                return true;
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
        drawRelief(dc, weather, WeatherField.RIGHT - fieldWidth(dc, label), kind, label);
        return true;
    }

    function drawTrend(dc, x, trend) {
        var y = TOP + 6;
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
        // Keep collecting pressure even while showing relief.
        pressureData.update(stamp);
        if (mode == 0 && relief(dc, stamp, weather, room)) { return; }
        var useElevation = mode == 2 || (mode == 0 && fallback == 1);
        var label = useElevation ? pressureData.elevationText() : pressureData.pressureText();
        var trend = useElevation ? null : pressureData.trend;
        var width = fieldWidth(dc, label) + (trend == null ? 0 : 11);
        var x = WeatherField.RIGHT - width;
        var icon = useElevation ? weather.ICONS[WeatherStrip.ELEVATION] : PRESSURE;
        WeatherField.drawIcon(dc, x, TOP, icon, INSET - 2);
        FaceText.draw(dc, x + INSET, TOP, label);
        if (trend != null) { drawTrend(dc, x + fieldWidth(dc, label) + 2, trend); }
    }
}
