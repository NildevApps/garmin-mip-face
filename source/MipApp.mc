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

// Native pixels on the 176px MIP display. A one-pixel divider separates cells.
module ActivityCell {
    const WIDTH = 47;
    const ROW_WIDTH = 2 * WIDTH + 1;
    const HEIGHT = 20;
    const PITCH = 21;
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
    const ACTIVITY_Y = 74;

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

    // Settings render the same face with an unsaved pair and a focused slot.
    function drawFace(dc, metrics, focus) {
        var now = Time.now();
        var clock = Gregorian.info(now, Time.FORMAT_SHORT);
        var displayWidth = dc.getWidth();
        var displayHeight = dc.getHeight();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        sky.draw(dc, now.value(), clock);
        if (focus == null) { secondClock.draw(dc, now); }
        // Battery slot in the 176-unit design grid; resolve against actual
        // display dimensions rather than the physical watch case diameter.
        battery.draw(dc,
            displayWidth * BATTERY_SLOT_X / DESIGN_GRID_SIZE,
            displayHeight * BATTERY_SLOT_Y / DESIGN_GRID_SIZE,
            displayWidth * BATTERY_SLOT_WIDTH / DESIGN_GRID_SIZE,
            displayHeight * BATTERY_SLOT_HEIGHT / DESIGN_GRID_SIZE);
        primaryClock.drawValues(dc,
            displayWidth * PRIMARY_CLOCK_X / DESIGN_GRID_SIZE,
            displayHeight * PRIMARY_CLOCK_Y / DESIGN_GRID_SIZE,
            displayWidth * 51 / DESIGN_GRID_SIZE,
            displayHeight * 93 / DESIGN_GRID_SIZE,
            clock.hour, clock.min);

        var divider = ACTIVITY_X + ActivityCell.WIDTH;
        var activity = (Toybox has :ActivityMonitor && ActivityMonitor has :getInfo)
            ? ActivityMonitor.getInfo() : null;
        heartRate.draw(dc, ACTIVITY_X, ACTIVITY_Y);
        floors.draw(dc, divider + 1, ACTIVITY_Y, activity);
        dc.fillRectangle(divider, ACTIVITY_Y, 1, ActivityCell.HEIGHT);
        var pitch = ActivityCell.PITCH;
        var stepsY = ACTIVITY_Y + pitch;
        steps.draw(dc, ACTIVITY_X, stepsY, activity);
        training.draw(dc, ACTIVITY_X, stepsY + pitch, metrics, focus, activity, now.value());
        if (focus == null) {
            weather.update(now.value());
            footer.update(now.value(), weather);
            var room = weather.draw(dc, now.value());
            footer.drawStatus(dc, now.value(), weather, room);
            footer.drawDate(dc, clock);
        }
    }
}
