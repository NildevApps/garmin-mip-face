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
    private var footer;
    private var pair;
    private var secondsSlot;
    const HOUR_Y = 56;

    function initialize() {
        WatchFace.initialize();
        sky = new SkyComplication();
        secondClock = new SecondClock();
        battery = new BatteryComplication();
        primaryClock = new PrimaryClock();
        heartRate = new HeartRateComplication();
        floors = new FloorsComplication();
        steps = new StepsComplication();
        training = new TrainingRow();
        weather = new WeatherStrip();
        footer = new Footer();
        pair = TrainingMetrics.loadPair();
    }

    function reloadSettings() {
        secondClock.reload();
        battery.reload();
        weather.reload();
        footer.reload();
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
        var x = ACTIVITY_X + (hour ? 0 : secondsSlot * (ActivityCell.WIDTH + 1));
        var y = hour ? HOUR_Y : ACTIVITY_Y + 2 * ActivityCell.PITCH;
        var digits = (Time.now().value() % 60).format("%02d");
        dc.setClip(x, y, hour ? 35 : ActivityCell.WIDTH, hour ? 16 : ActivityCell.HEIGHT);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();
        ActivityText.drawSeconds(dc, x, y, digits, hour);
        dc.clearClip();
    }

    // Settings render the same face with unsaved fields and a focused slot.
    function drawFace(dc, metrics, focus) {
        var now = Time.now();
        var clock = Gregorian.info(now, Time.FORMAT_SHORT);
        var displayWidth = dc.getWidth();
        var displayHeight = dc.getHeight();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();
        if (focus == null) {
            weather.update(now.value());
            footer.update(now.value(), weather);
        }
        sky.draw(dc, now.value(), clock);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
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
        var clockHeight = displayHeight * 97 / DESIGN_GRID_SIZE;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(clockX - 2, clockY - 2, clockWidth + 4, clockHeight + 4, 4);
        primaryClock.drawValues(dc, clockX, clockY, clockWidth, clockHeight, clock.hour, clock.min);

        var rightCell = ACTIVITY_X + ActivityCell.WIDTH + 1;
        var activity = (Toybox has :ActivityMonitor && ActivityMonitor has :getInfo)
            ? ActivityMonitor.getInfo() : null;
        heartRate.draw(dc, ACTIVITY_X, ACTIVITY_Y);
        floors.draw(dc, rightCell, ACTIVITY_Y, activity);
        var pitch = ActivityCell.PITCH;
        var stepsY = ACTIVITY_Y + pitch;
        steps.draw(dc, ACTIVITY_X, stepsY, activity);
        training.draw(dc, ACTIVITY_X, stepsY + pitch, metrics, focus, activity, now.value());
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        var delta = focus == null ? footer.alert(now.value()) : null;
        if (delta != null) {
            var direction = delta > 0 ? 1 : -1;
            footer.drawTrend(dc, ACTIVITY_X + 1, HOUR_Y + 8, direction);
            BoldDigits.draw(dc, ACTIVITY_X + 13, HOUR_Y + 2, (delta > 0 ? "+" : "") + delta.format("%d"));
        } else {
            training.drawField(dc, ACTIVITY_X, HOUR_Y, metrics[2],
                training.label(metrics[2], activity, now.value()), focus == 2, true);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        }
        if (focus == null) {
            secondsSlot = null;
            for (var i = 0; i < 3; i++) {
                if (metrics[i] == TrainingMetrics.SECONDS && (i != 2 || delta == null)) { secondsSlot = i; }
            }
            weather.draw(dc, now.value(), footer);
            footer.drawDate(dc, clock);
        }
    }
}
