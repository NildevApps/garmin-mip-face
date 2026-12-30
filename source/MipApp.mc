import Toybox.Application;
import Toybox.Graphics;
import Toybox.System;
import Toybox.WatchUi;

class MipApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [new MipFace()];
    }
}

class MipFace extends WatchUi.WatchFace {
    function initialize() {
        WatchFace.initialize();
    }

    function onUpdate(dc) {
        var clock = System.getClockTime();
        var time = clock.hour.format("%02d") + ":" + clock.min.format("%02d");
        var x = dc.getWidth() / 2;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawText(x, 65, Graphics.FONT_LARGE, time, Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(x, 112, Graphics.FONT_XTINY, "MIP FACE", Graphics.TEXT_JUSTIFY_CENTER);
    }
}
