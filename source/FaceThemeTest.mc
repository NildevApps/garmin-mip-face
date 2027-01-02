import Toybox.Application;
import Toybox.Graphics;
import Toybox.Test;

(:test)
function darkThemeDrawing(logger) {
    var key = FaceTheme.PROPERTY_KEY;
    var previous = Application.Properties.getValue(key);
    var battery = new BatteryComplication();
    var training = new TrainingRow();
    var light = new ActivityCanvas();
    var dark = new ActivityCanvas();
    // Use absolute pixel colors for the inversion comparison.
    light.backgroundColor = Graphics.COLOR_WHITE;
    dark.backgroundColor = Graphics.COLOR_WHITE;
    var mask = (1l << ActivityCell.WIDTH) - 1;
    try {
        Application.Properties.setValue(key, false);
        FaceTheme.reload();
        Test.assertEqual(Graphics.COLOR_BLACK, FaceTheme.foreground);
        Test.assertEqual(Graphics.COLOR_WHITE, FaceTheme.background);
        training.drawCell(light, 0, 0, TrainingMetrics.SECONDS, "58", false);

        Application.Properties.setValue(key, true);
        FaceTheme.reload();
        Test.assertEqual(Graphics.COLOR_WHITE, FaceTheme.foreground);
        Test.assertEqual(Graphics.COLOR_BLACK, FaceTheme.background);
        for (var y = 0; y < ActivityCell.HEIGHT; y++) { dark.rows[y] = mask; }
        training.drawCell(dark, 0, 0, TrainingMetrics.SECONDS, "58", false);
        for (var y = 0; y < ActivityCell.HEIGHT; y++) {
            Test.assertEqual(mask, light.rows[y] ^ dark.rows[y]);
        }

        var empty = new BatteryCanvas(20, 52, 19, 41);
        battery.drawLabel(empty, 29, 72, "999d", 90);
        Test.assertEqual(Graphics.COLOR_WHITE, empty.pointColor);
        var full = new BatteryCanvas(20, 52, 19, 41);
        battery.drawLabel(full, 29, 72, "999d", 54);
        Test.assertEqual(Graphics.COLOR_BLACK, full.pointColor);
    } finally {
        Application.Properties.setValue(key, previous);
        FaceTheme.reload();
    }
    return true;
}

(:test)
function independentSolarTheme(logger) {
    var mainKey = FaceTheme.PROPERTY_KEY;
    var solarKey = FaceTheme.SOLAR_KEY;
    var previousMain = Application.Properties.getValue(mainKey);
    var previousSolar = Application.Properties.getValue(solarKey);
    try {
        // Each of the four combinations must retain its own polarity.
        for (var main = 0; main < 2; main++) {
            Application.Properties.setValue(mainKey, main == 1);
            for (var solar = 0; solar < 2; solar++) {
                Application.Properties.setValue(solarKey, solar == 1);
                FaceTheme.reload();
                Test.assertEqual(main == 1, FaceTheme.enabled());
                Test.assertEqual(solar == 1, FaceTheme.solarEnabled());
                Test.assertEqual(main == 1 ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE, FaceTheme.background);
                Test.assertEqual(main == 1 ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK, FaceTheme.foreground);
                Test.assertEqual(solar == 1 ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE, FaceTheme.solarBackground);
                Test.assertEqual(solar == 1 ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK, FaceTheme.solarForeground);
            }
        }
    } finally {
        Application.Properties.setValue(mainKey, previousMain);
        Application.Properties.setValue(solarKey, previousSolar);
        FaceTheme.reload();
    }
    return true;
}
