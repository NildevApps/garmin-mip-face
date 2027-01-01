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
    for (var id = 0; id < TrainingMetrics.ITEMS.size(); id++) {
        var item = TrainingMetrics.ITEMS[id];
        var labels = [item[TrainingMetrics.WIDEST], "--"];
        for (var k = 0; k < labels.size(); k++) {
            var normal = new ActivityCanvas();
            normal.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            var focused = new ActivityCanvas();
            focused.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            row.drawCell(normal, 0, 0, id, labels[k], false);
            row.drawCell(focused, 0, 0, id, labels[k], true);
            var left = ActivityCell.WIDTH - 1 - ActivityText.width(labels[k]);
            Test.assert(left > TrainingMetrics.scaledIconWidth(item[TrainingMetrics.ICON_WIDTH]));
            for (var y = 0; y < ActivityCell.HEIGHT; y++) {
                Test.assertEqual(0l, normal.rows[y] & (1l << (left - 1)));
                Test.assertEqual(0l, normal.rows[y] & (1l << (ActivityCell.WIDTH - 1)));
                Test.assertEqual(((1l << ActivityCell.WIDTH) - 1), normal.rows[y] ^ focused.rows[y]);
            }
            Test.assert(focused.white);
        }
    }
    return true;
}

(:test)
function trainingEdits(logger) {
    var key = TrainingMetrics.PROPERTY_KEY;
    var before = Application.Properties.getValue(key);
    try {
        Application.Properties.setValue(key, "stress,stress");
        var editor = new TrainingEditor(new MipFace());
        Test.assertEqual(TrainingMetrics.SINCE, editor.preview[0]);
        Test.assertEqual(TrainingMetrics.RECOVERY, editor.preview[1]);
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
        Test.assertEqual(TrainingMetrics.RESTING, editor.preview[1]);
    } finally {
        Application.Properties.setValue(key, before);
    }
    return true;
}
