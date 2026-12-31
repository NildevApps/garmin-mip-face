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

// Capture one 31 x 12 cell. Each row fits in one positive Number.
(:test)
class ActivityCanvas {
    var rows;
    var white;
    function initialize() {
        rows = new [12];
        for (var i = 0; i < rows.size(); i++) { rows[i] = 0; }
    }
    function setColor(fg, bg) { white = fg == Graphics.COLOR_WHITE; }
    function drawPoint(x, y) {
        Test.assert(x >= 0 && x < 31 && y >= 0 && y < 12);
        var mask = 1 << x;
        rows[y] = white ? rows[y] | mask : rows[y] & ~mask;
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
    Test.assertEqual(0x7fe, empty.rows[0]);
    Test.assertEqual(0x801, empty.rows[1]);
    Test.assertEqual(0x801 | (7 << 7), empty.rows[2]);
    Test.assertEqual(0x801 | (15 << 2), empty.rows[9]);
    for (var fill = 1; fill <= 10; fill++) {
        var canvas = new ActivityCanvas();
        GoalBadge.draw(canvas, 0, 0, fill, floors.STAIRS);
        for (var y = 0; y < 12; y++) {
            // Only the ten inner pixels below the level should flip.
            var changed = (y >= 11 - fill && y < 11) ? 0x7fe : 0;
            Test.assertEqual(changed, canvas.rows[y] ^ empty.rows[y]);
        }
        Test.assert(canvas.white);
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
        Test.assertEqual(1 << 5, pulse.rows[9] & 0x3ff);
        var countLeft = 31 - BoldDigits.width(floors.countText(values[i]), 1);
        for (var y = 0; y < 12; y++) {
            Test.assertEqual(0, pulse.rows[y] & (1 << 10));
            Test.assertEqual(0, pulse.rows[y] & (3 << 29));
            Test.assertEqual(0, climb.rows[y] & 1);
            Test.assertEqual(0, climb.rows[y] & (1 << (countLeft - 1)));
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
        Test.assert(x >= 7 && x + width <= 19);
        badge.fillRectangle(x - 7, y, width, height);
    }
    function drawPoint(x, y) {
        Test.assert(badge.white);
        Test.assert(x >= 21 && x < 63 && y >= 2 && y <= 10);
        if (x > right) { right = x; }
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
        for (var y = 0; y < 12; y++) {
            var mask = y >= 11 - level && y < 11 ? 0x7fe : 0;
            Test.assertEqual(outline[y] ^ mask, canvas.badge.rows[y]);
        }
        Test.assertEqual(53, canvas.right);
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
        Test.assertEqual(labels[i].length() == 6 ? 55 : 53, canvas.right);
    }
    var missing = new StepsCanvas();
    steps.draw(missing, 0, 0, null);
    Test.assertEqual(0x801, missing.badge.rows[10]);
    Test.assertEqual(53, missing.right);
    return true;
}
