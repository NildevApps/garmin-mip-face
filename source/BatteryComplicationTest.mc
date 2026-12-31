import Toybox.Test;
import Toybox.Graphics;
import Toybox.Application;

(:test)
function batteryValues(logger) {
    Test.assertEqual("0%", BatteryData.percentText(BatteryData.percentage(0.0)));
    Test.assertEqual("9%", BatteryData.percentText(BatteryData.percentage(9.0)));
    Test.assertEqual("10%", BatteryData.percentText(BatteryData.percentage(10.0)));
    Test.assertEqual("99%", BatteryData.percentText(BatteryData.percentage(99.0)));
    Test.assertEqual("100%", BatteryData.percentText(BatteryData.percentage(100.0)));
    Test.assertEqual("63%", BatteryData.percentText(BatteryData.percentage(63.3)));
    Test.assertEqual("1%", BatteryData.percentText(BatteryData.percentage(0.4)));
    Test.assertEqual("99%", BatteryData.percentText(BatteryData.percentage(99.9)));
    Test.assertEqual("100%", BatteryData.percentText(BatteryData.percentage(101.0)));
    Test.assertEqual("--", BatteryData.percentText(BatteryData.percentage(null)));
    Test.assertEqual("--", BatteryData.percentText(BatteryData.percentage(-1.0)));
    Test.assertEqual("--", BatteryData.daysText(null));
    Test.assertEqual("--", BatteryData.daysText(-1.0));
    Test.assertEqual("<1d", BatteryData.daysText(0.5));
    Test.assertEqual("16d", BatteryData.daysText(16.9));
    Test.assertEqual("999d", BatteryData.daysText(999.9));
    Test.assertEqual("999+", BatteryData.daysText(1000.0));
    return true;
}

(:test)
function batteryProgress(logger) {
    // Evaluate every possible percentage at native and scaled heights.
    for (var height = 28; height <= 120; height += 1) {
        var previous = 0;
        for (var percent = 0; percent <= 100; percent++) {
            var rows = BatteryData.fillHeight(percent, height);
            Test.assert(rows >= previous);
            Test.assert(rows >= 0 && rows <= height);
            Test.assert((rows == 0) == (percent == 0));
            Test.assert((rows == height) == (percent == 100));
            previous = rows;
        }
    }
    Test.assertEqual(0, BatteryData.fillHeight(null, 50));
    Test.assert(!BatteryData.labelFilled(80, 70));
    Test.assert(BatteryData.labelFilled(70, 70));
    Test.assert(BatteryData.labelFilled(60, 70));
    Test.assert(!BatteryData.labelTransition(64, 64, 77));
    Test.assert(BatteryData.labelTransition(65, 64, 77));
    Test.assert(BatteryData.labelTransition(76, 64, 77));
    Test.assert(!BatteryData.labelTransition(77, 64, 77));
    return true;
}

(:test)
function batterySolar(logger) {
    Test.assertEqual(0, BatteryData.solarBars(null));
    Test.assertEqual(0, BatteryData.solarBars(-1));
    Test.assertEqual(0, BatteryData.solarBars(0));
    Test.assertEqual(0, BatteryData.solarBars(9));
    Test.assertEqual(1, BatteryData.solarBars(10));
    Test.assertEqual(1, BatteryData.solarBars(25));
    Test.assertEqual(2, BatteryData.solarBars(26));
    Test.assertEqual(3, BatteryData.solarBars(75));
    Test.assertEqual(4, BatteryData.solarBars(76));
    Test.assertEqual(4, BatteryData.solarBars(100));
    Test.assertEqual(4, BatteryData.solarBars(110));
    return true;
}

// Validate the actual drawing calls, without requiring a simulator bitmap.
(:test)
class BatteryCanvas {
    var foreground;
    var minX;
    var minY;
    var maxX;
    var maxY;
    var pointColor;
    var mixedPoints;
    var bolts;
    var circles;
    var rectangles;
    var lines;
    var points;
    var leftRailX;
    var rightRailX;
    var leftRail;
    var rightRail;

    function initialize(x, y, width, height) {
        minX = x;
        minY = y;
        maxX = x + width - 1;
        maxY = y + height - 1;
        mixedPoints = false;
        bolts = 0;
        circles = 0;
        rectangles = 0;
        lines = 0;
        points = 0;
        var edge = width / 29;
        if (edge < 1) { edge = 1; }
        leftRailX = minX + edge;
        rightRailX = maxX - edge;
        leftRail = new [height];
        rightRail = new [height];
    }

    function setColor(fg, bg) { foreground = fg; }
    function checkPoint(x, y) {
        Test.assert(x >= minX && x <= maxX && y >= minY && y <= maxY);
    }
    function fillRectangle(x, y, w, h) {
        Test.assert(w > 0 && h > 0);
        checkPoint(x, y);
        checkPoint(x + w - 1, y + h - 1);
        rectangles++;
        for (var row = y; row < y + h; row++) {
            if (leftRailX >= x && leftRailX < x + w) {
                leftRail[row - minY] = foreground;
            }
            if (rightRailX >= x && rightRailX < x + w) {
                rightRail[row - minY] = foreground;
            }
        }
    }
    function drawRectangle(x, y, w, h) {
        // The outline does not paint the interior.
        Test.assert(w > 0 && h > 0);
        checkPoint(x, y);
        checkPoint(x + w - 1, y + h - 1);
        rectangles++;
    }
    function drawPoint(x, y) {
        checkPoint(x, y);
        points++;
        if (pointColor != null && foreground != pointColor) { mixedPoints = true; }
        pointColor = foreground;
        if (x == leftRailX) { leftRail[y - minY] = foreground; }
        if (x == rightRailX) { rightRail[y - minY] = foreground; }
    }
    function drawLine(x, y, ex, ey) {
        checkPoint(x, y);
        checkPoint(ex, ey);
        lines++;
        if (y == ey) {
            var left = x < ex ? x : ex;
            var right = x > ex ? x : ex;
            if (leftRailX >= left && leftRailX <= right) {
                leftRail[y - minY] = foreground;
            }
            if (rightRailX >= left && rightRailX <= right) {
                rightRail[y - minY] = foreground;
            }
        }
    }
    function drawCircle(x, y, r) {
        checkPoint(x - r, y - r);
        checkPoint(x + r, y + r);
        circles++;
    }
    function fillPolygon(points) {
        for (var i = 0; i < points.size(); i++) {
            checkPoint(points[i][0], points[i][1]);
        }
        bolts++;
    }
}

(:test)
function batteryBoldGlyphs(logger) {
    var battery = new BatteryComplication();
    var chars = "0123456789%d-<+";
    // Original thin glyph pixel counts; every replacement should add ink
    // without increasing the 5x9 box or changing contrast polarity.
    var thinInk = [20, 15, 16, 17, 17, 19, 19, 13, 21, 19, 17, 18, 5, 9, 9];
    for (var i = 0; i < chars.length(); i++) {
        var glyph = chars.substring(i, i + 1);
        var white = new BatteryCanvas(27, 68, 5, 9);
        battery.drawLabel(white, 29, 72, 29, glyph, 78);
        Test.assert(white.points > thinInk[i]);
        Test.assert(!white.mixedPoints);
        Test.assertEqual(Graphics.COLOR_WHITE, white.pointColor);
        var black = new BatteryCanvas(27, 68, 5, 9);
        battery.drawLabel(black, 29, 72, 29, glyph, 67);
        Test.assertEqual(white.points, black.points);
        Test.assert(!black.mixedPoints);
        Test.assertEqual(Graphics.COLOR_BLACK, black.pointColor);
    }
    return true;
}

(:test)
function batteryDrawing(logger) {
    var battery = new BatteryComplication();
    var values = [0, 9, 10, 63, 99, 100, null];
    // 176x176 device slot and a doubled layout for scalability.
    for (var scale = 1; scale <= 2; scale++) {
        for (var i = 0; i < values.size(); i++) {
            var canvas = new BatteryCanvas(15 * scale, 52 * scale, 29 * scale, 80 * scale);
            battery.drawValues(canvas, 15 * scale, 52 * scale, 29 * scale,
                63 * scale, values[i], 16.5, false, 100, true);
            Test.assertEqual(0, canvas.bolts);
            Test.assertEqual(1, canvas.circles);
            Test.assertEqual(9, canvas.lines); // Eight solar rays and a label divider.
        }
        var wired = new BatteryCanvas(15 * scale, 52 * scale, 29 * scale, 63 * scale);
        battery.drawValues(wired, 15 * scale, 52 * scale, 29 * scale, 63 * scale,
            63, 16.5, true, 100, true);
        Test.assertEqual(1, wired.bolts);
        Test.assertEqual(0, wired.circles);
    }
    // When the level crosses a line of text, all glyph pixels still have
    // the same polarity, including the worst-width 100% label.
    var dark = new BatteryCanvas(15, 60, 29, 25);
    battery.drawLabel(dark, 29, 72, 29, "100%", 73);
    Test.assert(!dark.mixedPoints);
    Test.assertEqual(Graphics.COLOR_WHITE, dark.pointColor);
    Test.assertEqual(1, dark.rectangles);
    var light = new BatteryCanvas(15, 60, 29, 25);
    battery.drawLabel(light, 29, 72, 29, "100%", 71);
    Test.assert(!light.mixedPoints);
    Test.assertEqual(Graphics.COLOR_BLACK, light.pointColor);
    Test.assertEqual(1, light.rectangles);
    // At the exact cutout edges the overlay must disappear.
    var full = new BatteryCanvas(15, 60, 29, 25);
    battery.drawLabel(full, 29, 72, 29, "100%", 67);
    Test.assertEqual(0, full.rectangles);
    Test.assertEqual(Graphics.COLOR_BLACK, full.pointColor);
    var empty = new BatteryCanvas(15, 60, 29, 25);
    battery.drawLabel(empty, 29, 72, 29, "100%", 78);
    Test.assertEqual(0, empty.rectangles);
    Test.assertEqual(Graphics.COLOR_WHITE, empty.pointColor);
    // Disabled background: only the battery frame and terminal are drawn,
    // regardless of charge percentage; the actual values remain visible.
    var noFill = new BatteryCanvas(15, 52, 29, 80);
    battery.drawValues(noFill, 15, 52, 29, 63, 100, 16.5, false, 0, false);
    Test.assertEqual(2, noFill.rectangles);
    Test.assert(!noFill.mixedPoints);
    Test.assertEqual(Graphics.COLOR_WHITE, noFill.pointColor);
    return true;
}

(:test)
function batteryVisibleLevel(logger) {
    var battery = new BatteryComplication();
    // Check every percentage, including 75/70, with a worst-width day
    // estimate. Neither label may overwrite either moving level rail.
    for (var scale = 1; scale <= 2; scale++) {
        var x = 15 * scale;
        var y = 52 * scale;
        var width = 29 * scale;
        var height = 63 * scale;
        var bodyY = y + height / 20;
        var bottom = y + height - scale;
        var interior = bottom - (bodyY + scale);
        var previous = -1;
        for (var percent = 0; percent <= 100; percent++) {
            var canvas = new BatteryCanvas(x, y, width, height);
            battery.drawValues(canvas, x, y, width, height, percent,
                999.0, false, 0, true);
            var expected = BatteryData.fillHeight(percent, interior);
            var visibleRows = 0;
            for (var row = bodyY + scale; row < bottom; row++) {
                var white = row >= bottom - expected;
                Test.assertEqual(white, canvas.leftRail[row - y] == Graphics.COLOR_WHITE);
                Test.assertEqual(white, canvas.rightRail[row - y] == Graphics.COLOR_WHITE);
                if (white) { visibleRows++; }
            }
            Test.assertEqual(expected, visibleRows);
            Test.assert(visibleRows >= previous);
            previous = visibleRows;
        }
    }
    return true;
}

(:test)
function batterySetting(logger) {
    var previous = Application.Properties.getValue(BatterySettings.PROPERTY_KEY);
    try {
        Application.Properties.setValue(BatterySettings.PROPERTY_KEY, false);
        Test.assert(!BatterySettings.enabled());
        Application.Properties.setValue(BatterySettings.PROPERTY_KEY, true);
        Test.assert(BatterySettings.enabled());
    } finally {
        Application.Properties.setValue(BatterySettings.PROPERTY_KEY, previous);
    }
    return true;
}
