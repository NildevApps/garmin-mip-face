import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Test;

(:test)
function activityValues(logger) {
    var heart = new HeartRateComplication();
    Test.assert(!heart.valid(null));
    Test.assert(!heart.valid(0));
    Test.assert(!heart.valid(ActivityMonitor.INVALID_HR_SAMPLE));
    Test.assert(heart.valid(90));
    Test.assert(heart.valid(180));

    var floors = new FloorsComplication();
    Test.assertEqual("--", floors.countText(null));
    Test.assertEqual("--", floors.countText(-1));
    Test.assertEqual("0", floors.countText(0));
    Test.assertEqual("100", floors.countText(100));
    Test.assertEqual("999", floors.countText(999));
    Test.assertEqual("1k", floors.countText(1000));
    Test.assertEqual("1k+", floors.countText(1001));
    Test.assertEqual("9k+", floors.countText(10000));
    Test.assertEqual(0, GoalBadge.fillHeight(null, 10));
    Test.assertEqual(0, GoalBadge.fillHeight(6, null));
    Test.assertEqual(0, GoalBadge.fillHeight(6, 0));
    Test.assertEqual(0, GoalBadge.fillHeight(0, 10));
    Test.assertEqual(1, GoalBadge.fillHeight(1, 100));
    Test.assertEqual(6, GoalBadge.fillHeight(6, 10));
    Test.assertEqual(9, GoalBadge.fillHeight(99, 100));
    Test.assertEqual(10, GoalBadge.fillHeight(10, 10));
    Test.assertEqual(10, GoalBadge.fillHeight(20, 10));
    return true;
}

// Set bits represent ink against the cell's background.
(:test)
class ActivityCanvas {
    var metrics;
    var rows;
    var erase;
    var backgroundColor;
    var width = ActivityCell.WIDTH;
    function initialize() {
        backgroundColor = FaceTheme.background;
        metrics = Graphics.createBufferedBitmap({:width => 1, :height => 1}).get();
        rows = new [ActivityCell.HEIGHT];
        for (var i = 0; i < rows.size(); i++) { rows[i] = 0l; }
    }
    function getTextWidthInPixels(label, font) {
        Test.assertEqual(Graphics.FONT_TINY, font);
        return metrics.getDc().getTextWidthInPixels(label, font);
    }
    function drawText(x, y, font, label, justify) {
        Test.assertEqual(Graphics.TEXT_JUSTIFY_LEFT, justify);
        Test.assertEqual(1 - FaceText.LEADING, y);
        fillRectangle(x, y + FaceText.LEADING, getTextWidthInPixels(label, font), 13);
    }
    function setColor(fg, bg) { erase = fg == backgroundColor; }
    function drawPoint(x, y) {
        Test.assert(x >= 0 && x < width && y >= 0 && y < rows.size());
        var mask = 1l << x;
        rows[y] = erase ? rows[y] & ~mask : rows[y] | mask;
    }
    function fillRectangle(x, y, width, height) {
        for (var i = 0; i < height; i++) {
            for (var j = 0; j < width; j++) { drawPoint(x + j, y + i); }
        }
    }
}

(:test)
function stairsInversion(logger) {
    var floors = new FloorsComplication();
    var empty = new ActivityCanvas();
    GoalBadge.draw(empty, 0, 0, 0, floors.STAIRS);
    Test.assertEqual(0x7fel, empty.rows[0]);
    Test.assertEqual(0x801l, empty.rows[1]);
    Test.assertEqual(0x801l | (7 << 7), empty.rows[2]);
    Test.assertEqual(0x801l | (15 << 2), empty.rows[9]);
    for (var fill = 1; fill <= 10; fill++) {
        var canvas = new ActivityCanvas();
        GoalBadge.draw(canvas, 0, 0, fill, floors.STAIRS);
        for (var y = 0; y < 12; y++) {
            // Only the ten inner pixels below the level should flip.
            var changed = (y >= 11 - fill && y < 11) ? 0x7fel : 0l;
            Test.assertEqual(changed, canvas.rows[y] ^ empty.rows[y]);
        }
        Test.assert(!canvas.erase);
    }
    return true;
}

(:test)
function activityCellBounds(logger) {
    var heart = new HeartRateComplication();
    var floors = new FloorsComplication();
    var values = [null, 0, 9, 10, 99, 100, 188, 999, 1000, 1234, 12345];
    for (var i = 0; i < values.size(); i++) {
        var pulse = new ActivityCanvas();
        var climb = new ActivityCanvas();
        heart.drawValue(pulse, 0, 0, values[i]);
        floors.drawValues(climb, 0, 0, values[i], 10);
        Test.assertEqual(3l << 8, pulse.rows[17] & 0x3ffff);
        var countLeft = ActivityCell.WIDTH - ActivityText.width(floors.countText(values[i]));
        for (var y = 0; y < ActivityCell.HEIGHT; y++) {
            Test.assertEqual(0l, pulse.rows[y] & (1l << 18));
            Test.assertEqual(0l, pulse.rows[y] & (3l << (ActivityCell.WIDTH - 2)));
            Test.assertEqual(0l, climb.rows[y] & 1);
            Test.assertEqual(0l, climb.rows[y] & (1l << (countLeft - 1)));
        }
    }
    return true;
}

(:test)
class StepsCanvas {
    var badge;
    var right = 0;
    function initialize() { badge = new ActivityCanvas(); }
    function setColor(fg, bg) { badge.setColor(fg, bg); }
    function fillRectangle(x, y, width, height) {
        if (x < 7 + ActivityCell.ICON_SIZE) {
            Test.assert(x >= 7 && x + width <= 7 + ActivityCell.ICON_SIZE);
            badge.fillRectangle(x - 7, y - 1, width, height);
        } else {
            Test.assert(!badge.erase && x >= 7 + ActivityCell.ICON_SIZE + 2);
            Test.assert(y >= 1 && y + height <= ActivityCell.HEIGHT);
            if (x + width - 1 > right) { right = x + width - 1; }
            Test.assert(right < ActivityCell.ROW_WIDTH);
        }
    }
}

(:test)
function stepsProgress(logger) {
    var steps = new StepsComplication();
    // Expected unfilled split-heel pixels, including the frame, left bit first.
    var outline = [0x7fe, 0x801, 0x819, 0x81d, 0x99d, 0xb99,
                   0xb81, 0x999, 0x801, 0x981, 0x801, 0x7fe];
    for (var level = 0; level <= 10; level++) {
        var canvas = new StepsCanvas();
        steps.drawValues(canvas, 0, 0, level * 1000, 10000);
        for (var y = 0; y < ActivityCell.ICON_SIZE; y++) {
            var sourceY = ((y + 1) * GoalBadge.SIZE - 1) / ActivityCell.ICON_SIZE;
            var mask = sourceY >= 11 - level && sourceY < 11 ? 0x7fe : 0;
            var source = outline[sourceY] ^ mask;
            var expected = 0l;
            for (var x = 0; x < ActivityCell.ICON_SIZE; x++) {
                var sourceX = ((x + 1) * GoalBadge.SIZE - 1) / ActivityCell.ICON_SIZE;
                if ((source & (1 << sourceX)) != 0) { expected |= 1l << x; }
            }
            Test.assertEqual(expected, canvas.badge.rows[y]);
        }
        Test.assertEqual(ActivityCell.ROW_WIDTH - steps.RIGHT_INSET - 1, canvas.right);
    }
    Test.assertEqual(3, GoalBadge.fillHeight(2551, 10000));
    Test.assertEqual(10, GoalBadge.fillHeight(12345, 10000));
    Test.assertEqual(0, GoalBadge.fillHeight(2551, null));
    return true;
}

(:test)
function stepsValues(logger) {
    var steps = new StepsComplication();
    var values = [null, -1, 0, 9, 10, 99, 100, 2551, 10000, 99999, 100000, 999999, 1000000];
    var labels = ["--", "--", "0", "9", "10", "99", "100", "2551", "10000",
                  "99999", "100000", "999999", "999k+"];
    for (var i = 0; i < values.size(); i++) {
        Test.assertEqual(labels[i], steps.countText(values[i]));
        var canvas = new StepsCanvas();
        steps.drawValues(canvas, 0, 0, values[i], 10000);
        Test.assertEqual(ActivityCell.ROW_WIDTH - steps.RIGHT_INSET - 1, canvas.right);
    }
    var missing = new StepsCanvas();
    steps.draw(missing, 0, 0, null);
    // Only the outline should show between the heel and the sole.
    var gap = 8 * ActivityCell.ICON_SIZE / GoalBadge.SIZE;
    Test.assertEqual(1l | (3l << (ActivityCell.ICON_SIZE - 2)), missing.badge.rows[gap]);
    Test.assertEqual(ActivityCell.ROW_WIDTH - steps.RIGHT_INSET - 1, missing.right);
    return true;
}

(:test)
function nativeTypographyBounds(logger) {
    var dc = new ActivityCanvas();
    Test.assertEqual(27, FaceText.width(dc, "100"));
    Test.assertEqual(36, FaceText.width(dc, "9999"));
    var weather = new WeatherStrip();
    var status = new WeatherStatus();
    var room = weather.availableWidth("-99°", "100%", "100%");
    Test.assert(room >= status.fieldWidth("03:00+"));
    Test.assert(room >= status.fieldWidth("1018"));
    Test.assert(room >= status.fieldWidth("8848m"));
    Test.assert(weather.availableWidth("5°", "0%", "10") >= status.fieldWidth("1018") + 11);
    for (var i = 0; i < Footer.DAYS.size(); i++) {
        Test.assert(FaceText.width(dc, Footer.DAYS[i] + " 31/12") <= 94);
    }
    return true;
}
