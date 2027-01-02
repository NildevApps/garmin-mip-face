import Toybox.Application;
import Toybox.Graphics;

module FaceTheme {
    const PROPERTY_KEY = "darkTheme";
    const SOLAR_KEY = "darkSolar";
    var foreground = Graphics.COLOR_BLACK;
    var background = Graphics.COLOR_WHITE;
    var solarForeground = Graphics.COLOR_WHITE;
    var solarBackground = Graphics.COLOR_BLACK;

    function enabled() {
        return Application.Properties.getValue(PROPERTY_KEY) == true;
    }

    function solarEnabled() {
        return Application.Properties.getValue(SOLAR_KEY) != false;
    }

    function reload() {
        var dark = enabled();
        foreground = dark ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        background = dark ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE;
        var darkSolar = solarEnabled();
        solarForeground = darkSolar ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        solarBackground = darkSolar ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE;
    }
}
