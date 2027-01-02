import Toybox.Application;
import Toybox.Graphics;
import Toybox.Test;
import Toybox.Time;

(:test)
class TrainingSample {
    var startTime;
    var duration;
    function initialize(start, seconds) {
        startTime = start == null ? null : new Time.Moment(start);
        duration = seconds == null ? null : new Time.Duration(seconds);
    }
}

(:test)
class TrainingHistory {
    private var entries;
    private var index = 0;
    function initialize(samples) { entries = samples; }
    function next() {
        if (index >= entries.size()) { return null; }
        index++;
        return entries[index - 1];
    }
}

(:test)
function workoutHistory(logger) {
    var history = new TrainingHistory([
        new TrainingSample(null, 100), new TrainingSample(88000, null),
        new TrainingSample(86000, 1800), // Crosses midnight and ends last.
        new TrainingSample(87000, 120), new TrainingSample(88900, 0),
        new TrainingSample(90001, 60), new TrainingSample(89800, 400)
    ]);
    var latest = TrainingMetrics.latestEnd(history, 90000);
    Test.assertEqual(87800, latest);
    Test.assertEqual("36m", TrainingMetrics.elapsedText(90000 - latest));
    Test.assert(TrainingMetrics.latestEnd(new TrainingHistory([]), 90000) == null);
    Test.assertEqual("--", TrainingMetrics.elapsedText(null));
    Test.assertEqual("--", TrainingMetrics.elapsedText(-1));
    Test.assertEqual("0m", TrainingMetrics.elapsedText(0));
    Test.assertEqual("59m", TrainingMetrics.elapsedText(3599));
    Test.assertEqual("1h", TrainingMetrics.elapsedText(3600));
    Test.assertEqual("99h", TrainingMetrics.elapsedText(359999));
    Test.assertEqual("4d", TrainingMetrics.elapsedText(360000));
    Test.assertEqual("99+", TrainingMetrics.elapsedText(100 * 86400));
    return true;
}

(:test)
class TrainingInfo {
    var timeToRecovery = 0;
    var stressScore = 100;
    var activeMinutesWeek;
}

(:test)
function trainingReadings(logger) {
    var row = new TrainingRow();
    var info = new TrainingInfo();
    Test.assertEqual("0h", row.label(TrainingMetrics.RECOVERY, info, 0));
    info.timeToRecovery = 32;
    Test.assertEqual("32h", row.label(TrainingMetrics.RECOVERY, info, 0));
    Test.assertEqual("--", row.label(TrainingMetrics.RECOVERY, null, 0));
    Test.assertEqual("100", row.label(TrainingMetrics.STRESS, info, 0));
    info.stressScore = -1;
    Test.assertEqual("--", row.label(TrainingMetrics.STRESS, info, 0));
    Test.assertEqual("--", row.label(TrainingMetrics.WEEK, info, 0));
    Test.assertEqual("9999", TrainingMetrics.weeklyText(9999));
    Test.assertEqual("10k+", TrainingMetrics.weeklyText(10001));
    return true;
}

(:test)
function trainingCellBounds(logger) {
    var row = new TrainingRow();
    for (var id = 0; id < TrainingMetrics.KEYS.size(); id++) {
        var labels = [id == TrainingMetrics.WEEK ? "9999" : "999", "--"];
        if (id == TrainingMetrics.SECONDS) { labels = ["00", "59"]; }
        if (id == TrainingMetrics.DISTANCE) { labels = ["12.3km", "99.9mi"]; }
        for (var k = 0; k < labels.size(); k++) {
            var normal = new ActivityCanvas();
            normal.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            var focused = new ActivityCanvas();
            focused.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            row.drawCell(normal, 0, 0, id, labels[k], false);
            row.drawCell(focused, 0, 0, id, labels[k], true);
            var left = ActivityCell.WIDTH - 1 - ((id == TrainingMetrics.DISTANCE || id == TrainingMetrics.DAYS) ? BoldDigits.width(labels[k]) : ActivityText.width(labels[k]));

            for (var y = 0; y < ActivityCell.HEIGHT; y++) {
                if (id == TrainingMetrics.SECONDS || id == TrainingMetrics.DISTANCE) {
                    Test.assertEqual(0l, normal.rows[y] & 31l);
                } else {
                    Test.assertEqual(0l, normal.rows[y] & (1l << (left - 1)));
                }
                Test.assertEqual(0l, normal.rows[y] & (1l << (ActivityCell.WIDTH - 1)));
                Test.assertEqual(((1l << ActivityCell.WIDTH) - 1), normal.rows[y] ^ focused.rows[y]);
            }
            Test.assert(focused.white);
        }
    }
    return true;
}

(:test)
function distanceHourBounds(logger) {
    var row = new TrainingRow();
    var labels = ["2.5km", "12.3km", "99.9km", "99.9mi", "100km"];
    for (var i = 0; i < labels.size(); i++) {
        var canvas = new ActivityCanvas();
        row.drawField(canvas, 0, 0, TrainingMetrics.DISTANCE, labels[i], false, true);
        var unit = new ActivityCanvas();
        BoldDigits.draw(unit, 0, 0, labels[i].substring(labels[i].length() - 2, labels[i].length()));
        var right = 34;
        while (right > 0 && (canvas.rows[15] & (1l << right)) == 0) { right--; }
        var start = right - (i == 3 ? 9 : 10);
        Test.assert(start > 0 && canvas.rows[0] != 0l);
        for (var y = 0; y < ActivityCell.HEIGHT; y++) {
            Test.assertEqual(0l, canvas.rows[y] & 1l);
            Test.assertEqual(0l, canvas.rows[y] >> 35);
            if (y >= 16) { Test.assertEqual(0l, canvas.rows[y]); }
            if (y >= 4 && y < 16) {
                Test.assertEqual(unit.rows[y - 4], canvas.rows[y] >> start);
            }
        }
    }
    return true;
}

(:test)
function secondsBounds(logger) {
    var row = new TrainingRow();
    for (var slot = 0; slot < 2; slot++) {
        var hour = slot == 1;
        var canvas = new ActivityCanvas();
        row.drawField(canvas, 0, 0, TrainingMetrics.SECONDS, "88", false, hour);
        var width = hour ? 35 : ActivityCell.WIDTH;
        var height = hour ? 16 : ActivityCell.HEIGHT;
        var margin = hour ? 4 : 6;
        var allowed = ((1l << (width - 2 * margin)) - 1) << margin;
        for (var y = 0; y < ActivityCell.HEIGHT; y++) {
            var ink = canvas.rows[y];
            Test.assertEqual(ink, ink & allowed);
            Test.assertEqual(hour ? y < height : (y > 0 && y < height - 1), ink != 0l);
        }
    }
    return true;
}

(:test)
function expandedTrainingBounds(logger) {
    var row = new TrainingRow();
    var width = ActivityCell.LARGE_DATA_WIDTH;
    var height = ActivityCell.LARGE_HEIGHT;
    for (var id = 0; id < TrainingMetrics.KEYS.size(); id++) {
        var canvas = new ActivityCanvas();
        canvas.width = width;
        canvas.rows = new [height];
        for (var y = 0; y < height; y++) { canvas.rows[y] = 0l; }
        var label = id == TrainingMetrics.SECONDS ? "58" : "999";
        if (id == TrainingMetrics.DISTANCE) { label = "99.9km"; }
        if (id == TrainingMetrics.WEEK) { label = "9999"; }
        row.drawFieldSized(canvas, 0, 0, id, label, false, false, width, height);
        if (id == TrainingMetrics.SECONDS) {
            var partial = new ActivityCanvas();
            partial.width = width;
            partial.rows = new [height];
            for (var y = 0; y < height; y++) { partial.rows[y] = 0l; }
            ActivityText.drawSecondsSized(partial, 0, 0, label, false, width, height);
            for (var y = 0; y < height; y++) { Test.assertEqual(canvas.rows[y], partial.rows[y]); }
        }
    }
    return true;
}

(:test)
function trainingEdits(logger) {
    var key = TrainingMetrics.PROPERTY_KEY;
    var before = Application.Properties.getValue(key);
    var hour = Application.Properties.getValue("hourMetric");
    try {
        Application.Properties.setValue("hourMetric", "distance");
        Application.Properties.setValue(key, "stress,stress");
        var editor = new TrainingEditor(new MipFace());
        Test.assertEqual(TrainingMetrics.SINCE, editor.preview[0]);
        Test.assertEqual(TrainingMetrics.RECOVERY, editor.preview[1]);
        editor.move(-1);
        Test.assertEqual(2, editor.slot);
        editor.select();
        for (var j = 0; j < 5; j++) { editor.move(-1); }
        Test.assertEqual(TrainingMetrics.DISTANCE, editor.preview[0]);
        Test.assertEqual(TrainingMetrics.SINCE, editor.preview[2]);
        editor.cancel();
        editor.move(1);
        editor.select();
        editor.move(1);
        Test.assertEqual(TrainingMetrics.SINCE, editor.preview[1]);
        editor.move(1);
        Test.assertEqual(TrainingMetrics.RECOVERY, editor.preview[1]);
        editor.cancel();
        Test.assertEqual("stress,stress", Application.Properties.getValue(key));
        editor.move(1);
        editor.select();
        editor.move(-1);
        editor.select();
        Test.assertEqual("recovery,since", Application.Properties.getValue(key));
        Test.assertEqual(TrainingMetrics.SINCE, TrainingMetrics.loadPair()[1]);
        editor.select();
        editor.move(-1);
        Test.assertEqual(TrainingMetrics.EMPTY, editor.preview[1]);
        TrainingMetrics.savePair([TrainingMetrics.EMPTY, TrainingMetrics.EMPTY, TrainingMetrics.EMPTY]);
        var saved = TrainingMetrics.loadPair();
        Test.assertEqual(TrainingMetrics.EMPTY, saved[0]);
        Test.assertEqual(TrainingMetrics.EMPTY, saved[1]);
        Test.assertEqual(TrainingMetrics.EMPTY, saved[2]);
    } finally {
        Application.Properties.setValue("hourMetric", hour);
        Application.Properties.setValue(key, before);
    }
    return true;
}

(:test)
function fieldFormatting(logger) {
    Test.assertEqual("0.0km", TrainingMetrics.distanceText(0, false));
    Test.assertEqual("12.3km", TrainingMetrics.distanceText(1234000, false));
    Test.assertEqual("1.0mi", TrainingMetrics.distanceText(160934, true));
    Test.assertEqual("--km", TrainingMetrics.distanceText(null, false));
    Test.assertEqual("23:09", TrainingMetrics.raceText(1389));
    Test.assertEqual("3h45", TrainingMetrics.raceText(13500));
    Test.assertEqual("16:05", TrainingMetrics.eventText("4:05 PM"));
    Test.assertEqual("00:01", TrainingMetrics.eventText("12:01 am"));
    Test.assertEqual("--", TrainingMetrics.eventText(null));
    var row = new TrainingRow();
    Test.assertEqual("03", row.label(TrainingMetrics.SECONDS, null, 63));
    Test.assertEqual("", row.label(TrainingMetrics.EMPTY, null, 0));
    return true;
}

(:test)
function allDataFields(logger) {
    var row = new TrainingRow();
    var dc = new ActivityCanvas();
    var now = Time.now().value();
    for (var i = 0; i < TrainingMetrics.KEYS.size(); i++) {
        logger.debug(TrainingMetrics.title(i));
        var label = row.label(i, Toybox.ActivityMonitor.getInfo(), now);
        Test.assert(BoldDigits.width(label) <= (i == TrainingMetrics.DISTANCE ? 35 : 26));
        row.drawCell(dc, 0, 0, i, label, false);
        row.drawField(dc, 0, 0, i, label, true, true);
    }
    return true;
}
