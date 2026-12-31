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
        return SecondZone.menu();
    }

    function onSettingsChanged() {
        if (face != null) { face.reloadZone(); }
        WatchUi.requestUpdate();
    }
}

class MipFace extends WatchUi.WatchFace {
    private var sky;
    private var secondClock;
    private var clockText;
    private var lastMinute;

    function initialize() {
        WatchFace.initialize();
        sky = new SkyComplication();
        secondClock = new SecondClock();
    }

    function reloadZone() {
        secondClock.reload();
    }

    function onShow() {
        reloadZone();
    }

    function onUpdate(dc) {
        var now = Time.now();
        var clock = Gregorian.info(now, Time.FORMAT_SHORT);
        var minute = clock.hour * SkyTime.MINUTES_PER_HOUR + clock.min;
        if (minute != lastMinute) {
            clockText = clock.hour.format("%02d") + ":" + clock.min.format("%02d");
            lastMinute = minute;
        }
        var x = dc.getWidth() / 2;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        sky.draw(dc, now.value(), clock);
        secondClock.draw(dc, now);
        dc.drawText(x, 65, Graphics.FONT_LARGE, clockText, Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(x, 112, Graphics.FONT_XTINY, "MIP FACE", Graphics.TEXT_JUSTIFY_CENTER);
    }
}
