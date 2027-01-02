import Toybox.Application;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class MipApp extends Application.AppBase {
    private var face;
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        face = new MipFace();
        return [face];
    }

    function getSettingsView() {
        if (face == null) { face = new MipFace(); }
        return FaceSettings.menu(face);
    }

    function onSettingsChanged() {
        if (face != null) { face.reloadSettings(); }
        WatchUi.requestUpdate();
    }
}

// Native pixels on the 176px MIP display. Leave a one-pixel gap between cells.
module ActivityCell {
    const WIDTH = 47;
    const ROW_WIDTH = 2 * WIDTH + 1;
    const HEIGHT = 22;
    const PITCH = HEIGHT + 1;
    const ICON_SIZE = HEIGHT - 2;
    const LARGE_HEIGHT = 26;
    // The lower right corner tapers below the steps row.
    const LARGE_DATA_WIDTH = 41;
}

// FONT_TINY has six pixels of leading above its numerals on the Instinct.
module FaceText {
    const FONT = Graphics.FONT_TINY;
    const LEADING = 6;

    function width(dc, label) {
        return dc.getTextWidthInPixels(label, FONT);
    }

    function draw(dc, x, top, label) {
        dc.drawText(x, top - LEADING, FONT, label, Graphics.TEXT_JUSTIFY_LEFT);
    }
}

class MipFace extends WatchUi.WatchFace {
    // The reference layout uses a square 176-unit coordinate grid.
    const DESIGN_GRID_SIZE = 176;
    const BATTERY_SLOT_X = 3;
    const BATTERY_SLOT_Y = 49;
    const BATTERY_SLOT_WIDTH = 19;
    const BATTERY_SLOT_HEIGHT = 75;
    const PRIMARY_CLOCK_X = 24;
    const PRIMARY_CLOCK_Y = 43;
    const ACTIVITY_X = 77;
    const ACTIVITY_Y = 73;

    private var sky;
    private var secondClock;
    private var battery;
    private var primaryClock;
    private var heartRate;
    private var floors;
    private var steps;
    private var training;
    private var weather;
    private var weatherStatus;
    private var pair;
    private var secondsSlot;
    private var showWeather;
    const HOUR_Y = 56;

    function initialize() {
        WatchFace.initialize();
        FaceTheme.reload();
        sky = new SkyComplication();
        secondClock = new SecondClock();
        battery = new BatteryComplication();
        primaryClock = new PrimaryClock();
        heartRate = new HeartRateComplication();
        floors = new FloorsComplication();
        steps = new StepsComplication();
        training = new TrainingRow();
        weather = new WeatherStrip();
        weatherStatus = new WeatherStatus();
        pair = TrainingMetrics.loadPair();
        showWeather = WeatherSettings.visible();
    }

    function reloadSettings() {
        FaceTheme.reload();
        var visible = WeatherSettings.visible();
        if (showWeather != visible) {
            weather.reset();
            weatherStatus.resetForecast();
            secondsSlot = null;
        }
        showWeather = visible;
        secondClock.reload();
        battery.reload();
        weather.reload();
        weatherStatus.reload();
        pair = TrainingMetrics.loadPair();
    }

    function onShow() {
        reloadSettings();
        training.refresh();
    }

    function onUpdate(dc) {
        drawFace(dc, pair, null);
    }

    function onPartialUpdate(dc) {
        if (secondsSlot == null) { return; }
        var hour = secondsSlot == 2;
        var width = hour ? 35 : (showWeather ? ActivityCell.WIDTH : ActivityCell.LARGE_DATA_WIDTH);
        var height = hour ? 16 : (showWeather ? ActivityCell.HEIGHT : ActivityCell.LARGE_HEIGHT);
        var x = ACTIVITY_X + (hour ? 0 : secondsSlot * (width + 1));
        var y = hour ? HOUR_Y : ACTIVITY_Y + 2 * (height + 1);
        var digits = (Time.now().value() % 60).format("%02d");
        dc.setClip(x, y, width, height);
        dc.setColor(FaceTheme.foreground, FaceTheme.background);
        dc.clear();
        ActivityText.drawSecondsSized(dc, x, y, digits, hour, width, height);
        dc.clearClip();
    }

    // Settings render the same face with unsaved fields and a focused slot.
    function drawFace(dc, metrics, focus) {
        var now = Time.now();
        var clock = Gregorian.info(now, Time.FORMAT_SHORT);
        var displayWidth = dc.getWidth();
        var displayHeight = dc.getHeight();
        dc.setColor(FaceTheme.foreground, FaceTheme.background);
        dc.clear();
        if (focus == null && showWeather) {
            weather.update(now.value());
            weatherStatus.update(now.value(), weather);
        }
        sky.draw(dc, now.value(), clock);
        dc.setColor(FaceTheme.foreground, FaceTheme.background);
        if (focus == null) { secondClock.draw(dc, now); }
        // Battery slot in the 176-unit design grid; resolve against actual
        // display dimensions rather than the physical watch case diameter.
        battery.draw(dc,
            displayWidth * BATTERY_SLOT_X / DESIGN_GRID_SIZE,
            displayHeight * BATTERY_SLOT_Y / DESIGN_GRID_SIZE,
            displayWidth * BATTERY_SLOT_WIDTH / DESIGN_GRID_SIZE,
            displayHeight * BATTERY_SLOT_HEIGHT / DESIGN_GRID_SIZE);
        var clockX = displayWidth * PRIMARY_CLOCK_X / DESIGN_GRID_SIZE;
        var clockY = displayHeight * PRIMARY_CLOCK_Y / DESIGN_GRID_SIZE;
        var clockWidth = displayWidth * 51 / DESIGN_GRID_SIZE;
        // The editor reserves the bottom area for metric names and controls.
        var expanded = !showWeather && focus == null;
        var clockHeight = displayHeight * (expanded ? 110 : 97) / DESIGN_GRID_SIZE;
        dc.setColor(FaceTheme.foreground, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(clockX - 2, clockY - 2, clockWidth + 4, clockHeight + 4, 4);
        primaryClock.drawValues(dc, clockX, clockY, clockWidth, clockHeight, clock.hour, clock.min);

        var rightCell = ACTIVITY_X + ActivityCell.WIDTH + 1;
        var activity = (Toybox has :ActivityMonitor && ActivityMonitor has :getInfo)
            ? ActivityMonitor.getInfo() : null;
        var height = expanded ? ActivityCell.LARGE_HEIGHT : ActivityCell.HEIGHT;
        var pitch = height + 1;
        heartRate.drawSized(dc, ACTIVITY_X, ACTIVITY_Y, height);
        floors.drawSized(dc, rightCell, ACTIVITY_Y, activity, height);
        var stepsY = ACTIVITY_Y + pitch;
        steps.drawSized(dc, ACTIVITY_X, stepsY, activity, height);
        var fieldWidth = expanded ? ActivityCell.LARGE_DATA_WIDTH : ActivityCell.WIDTH;
        training.drawSized(dc, ACTIVITY_X, stepsY + pitch, metrics, focus, activity, now.value(), fieldWidth, height);
        dc.setColor(FaceTheme.foreground, FaceTheme.background);
        var delta = focus == null ? weatherStatus.alert(now.value()) : null;
        if (delta != null) {
            var direction = delta > 0 ? 1 : -1;
            weatherStatus.drawTrend(dc, ACTIVITY_X + 1, HOUR_Y + 8, direction);
            BoldDigits.draw(dc, ACTIVITY_X + 13, HOUR_Y + 2, (delta > 0 ? "+" : "") + delta.format("%d"));
        } else {
            training.drawField(dc, ACTIVITY_X, HOUR_Y, metrics[2],
                training.label(metrics[2], activity, now.value()), focus == 2, true);
            dc.setColor(FaceTheme.foreground, FaceTheme.background);
        }
        if (focus == null) {
            secondsSlot = null;
            for (var i = 0; i < 3; i++) {
                if (metrics[i] == TrainingMetrics.SECONDS && (i != 2 || delta == null)) { secondsSlot = i; }
            }
            if (showWeather) { weather.draw(dc, now.value(), weatherStatus); }
            Footer.drawDate(dc, clock);
        }
    }
}
