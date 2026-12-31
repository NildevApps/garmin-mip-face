import Toybox.Application;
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
        return FaceSettings.menu();
    }

    function onSettingsChanged() {
        if (face != null) { face.reloadSettings(); }
        WatchUi.requestUpdate();
    }
}

class MipFace extends WatchUi.WatchFace {
    // The reference layout uses a square 176-unit coordinate grid.
    const DESIGN_GRID_SIZE = 176;
    const BATTERY_SLOT_X = 15;
    const BATTERY_SLOT_Y = 52;
    const BATTERY_SLOT_WIDTH = 29;
    const BATTERY_SLOT_HEIGHT = 63;
    const PRIMARY_CLOCK_Y = 65;
    const PLACEHOLDER_LABEL_Y = 112;

    private var sky;
    private var secondClock;
    private var battery;
    private var clockText;
    private var lastMinute;

    function initialize() {
        WatchFace.initialize();
        sky = new SkyComplication();
        secondClock = new SecondClock();
        battery = new BatteryComplication();
    }

    function reloadSettings() {
        secondClock.reload();
        battery.reload();
    }

    function onShow() {
        reloadSettings();
    }

    function onUpdate(dc) {
        var now = Time.now();
        var clock = Gregorian.info(now, Time.FORMAT_SHORT);
        var minute = clock.hour * SkyTime.MINUTES_PER_HOUR + clock.min;
        if (minute != lastMinute) {
            clockText = clock.hour.format("%02d") + ":" + clock.min.format("%02d");
            lastMinute = minute;
        }
        var displayWidth = dc.getWidth();
        var displayHeight = dc.getHeight();
        var centerX = displayWidth / 2;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        sky.draw(dc, now.value(), clock);
        secondClock.draw(dc, now);
        // Battery slot in the 176-unit design grid; resolve against actual
        // display dimensions rather than the physical watch case diameter.
        battery.draw(dc,
            displayWidth * BATTERY_SLOT_X / DESIGN_GRID_SIZE,
            displayHeight * BATTERY_SLOT_Y / DESIGN_GRID_SIZE,
            displayWidth * BATTERY_SLOT_WIDTH / DESIGN_GRID_SIZE,
            displayHeight * BATTERY_SLOT_HEIGHT / DESIGN_GRID_SIZE);
        dc.drawText(centerX, PRIMARY_CLOCK_Y, Graphics.FONT_LARGE, clockText, Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(centerX, PLACEHOLDER_LABEL_Y, Graphics.FONT_XTINY, "MIP FACE", Graphics.TEXT_JUSTIFY_CENTER);
    }
}
