import Toybox.Time;
import Toybox.Graphics;

class Footer {
    const CENTER = 88;
    const MAX_WIDTH = 118;
    const TOP = 158;
    const GAP = 5;
    const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    const PRESSURE = [126,129,129,153,165,129,129,129,126];
    private var pressureData;
    private var mode;
    private var priority;
    private var format;
    private var fallback;
    private var revision;
    private var active;
    private var estimates;

    function initialize() {
        pressureData = new PressureData();
        reload();
    }

    function reload() {
        mode = FooterSettings.selected(0);
        priority = FooterSettings.selected(1);
        format = FooterSettings.selected(2);
        fallback = FooterSettings.selected(3);
        revision = null;
    }

    function dateText(clock) {
        return DAYS[clock.day_of_week - 1] + " " + clock.day.format("%02d") + "/" + clock.month.format("%02d");
    }

    function update(stamp, weather) {
        if (revision == weather.revision) { return; }
        revision = weather.revision;
        active = [false, false];
        estimates = [null, null];
        if (!WeatherPolicy.fresh(weather.current, stamp)) { return; }
        for (var i = 0; i < 2; i++) {
            active[i] = ReliefPolicy.active(weather.current, i);
            if (active[i]) { estimates[i] = ReliefPolicy.estimate(weather.hours, stamp, i); }
        }
    }

    function fieldWidth(text) { return 11 + BoldDigits.width(text, 1); }

    // Center the complete date and weather group in the lower octagonal mask.
    function drawDate(dc, date, rightWidth) {
        var dateWidth = BoldDigits.width(date, 1);
        var x = CENTER - (dateWidth + GAP + rightWidth) / 2;
        BoldDigits.draw(dc, x, TOP, date, 1);
        x += dateWidth;
        dc.fillRectangle(x + 2, TOP, 1, 9);
        return x + GAP;
    }

    function drawRelief(dc, weather, x, kind, text) {
        weather.drawIcon(dc, x, TOP, kind == ReliefPolicy.WIND ? WeatherSettings.WIND : WeatherStrip.RAIN);
        BoldDigits.draw(dc, x + 11, TOP, text, 1);
    }

    function relief(dc, stamp, weather, date) {
        if (!WeatherPolicy.fresh(weather.current, stamp) || (!active[0] && !active[1])) { return false; }
        var wind = estimates[0] != null && estimates[0] > stamp;
        var rain = estimates[1] != null && estimates[1] > stamp;
        var available = MAX_WIDTH - BoldDigits.width(date, 1) - GAP;
        if (wind && rain) {
            var w = ReliefPolicy.countdown(estimates[0], stamp);
            var r = ReliefPolicy.countdown(estimates[1], stamp);
            var width = fieldWidth(w) + fieldWidth(r) + 3;
            if (width <= available) {
                var x = drawDate(dc, date, width);
                drawRelief(dc, weather, x, ReliefPolicy.WIND, w);
                x += fieldWidth(w);
                dc.fillRectangle(x + 1, TOP, 1, 9);
                drawRelief(dc, weather, x + 3, ReliefPolicy.RAIN, r);
                return true;
            }
        }
        var kind = priority;
        if (wind || rain) {
            if ((kind == ReliefPolicy.WIND && !wind) || (kind == ReliefPolicy.RAIN && !rain)) { kind = 1 - kind; }
        } else if (!active[kind]) { kind = 1 - kind; }
        var stampAt = estimates[kind];
        var label = format == 1 ? ReliefPolicy.countdown(stampAt, stamp) : ReliefPolicy.clockText(stampAt, stamp);
        drawRelief(dc, weather, drawDate(dc, date, fieldWidth(label)), kind, label);
        return true;
    }

    function drawPressureIcon(dc, x) {
        for (var row = 0; row < PRESSURE.size(); row++) {
            for (var col = 0; col < 9; col++) {
                if ((PRESSURE[row] & (1 << col)) != 0) { dc.drawPoint(x + col, TOP + row); }
            }
        }
    }

    function drawTrend(dc, x, trend) {
        var y = TOP + 4;
        dc.drawLine(x, y + trend * 3, x + 6, y - trend * 3);
        var endY = y - trend * 3;
        if (trend == 0) {
            dc.drawLine(x + 3, y - 3, x + 6, y);
            dc.drawLine(x + 3, y + 3, x + 6, y);
            return;
        }
        dc.drawLine(x + 3, endY, x + 6, endY);
        dc.drawLine(x + 6, endY, x + 6, endY + trend * 3);
    }

    function draw(dc, stamp, clock, weather) {
        var date = dateText(clock);
        update(stamp, weather);
        // Keep collecting pressure even while the footer is showing relief.
        pressureData.update(stamp);
        if (mode == 0 && relief(dc, stamp, weather, date)) { return; }
        var useElevation = mode == 2 || (mode == 0 && fallback == 1);
        var label = useElevation ? pressureData.elevationText() : pressureData.pressureText();
        var trend = useElevation ? null : pressureData.trend;
        var width = fieldWidth(label) + (trend == null ? 0 : 9);
        var x = drawDate(dc, date, width);
        if (useElevation) { weather.drawIcon(dc, x, TOP, WeatherStrip.ELEVATION); }
        else { drawPressureIcon(dc, x); }
        BoldDigits.draw(dc, x + 11, TOP, label, 1);
        if (trend != null) { drawTrend(dc, x + fieldWidth(label) + 2, trend); }
    }
}
