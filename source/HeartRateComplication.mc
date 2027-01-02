import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Time;

class HeartRateComplication {
    const MAX_AGE_SECONDS = 120;

    function initialize() {}

    function valid(bpm) {
        return bpm != null && bpm > 0 && bpm < ActivityMonitor.INVALID_HR_SAMPLE;
    }

    function current() {
        if (Toybox has :Activity && Activity has :getActivityInfo) {
            var info = Activity.getActivityInfo();
            if (info != null && info has :currentHeartRate && valid(info.currentHeartRate)) {
                return info.currentHeartRate;
            }
        }
        // Only use the newest recent reading. Do not skip an invalid sample
        // and show an older pulse when the watch has been taken off.
        if (Toybox has :ActivityMonitor && ActivityMonitor has :getHeartRateHistory) {
            var history = ActivityMonitor.getHeartRateHistory(new Time.Duration(MAX_AGE_SECONDS), true);
            var sample = history.next();
            if (sample != null && valid(sample.heartRate)) { return sample.heartRate; }
        }
        return null;
    }

    function draw(dc, x, y) {
        drawValue(dc, x, y, current());
    }

    function drawValue(dc, x, y, bpm) {
        drawValueSized(dc, x, y, bpm, ActivityCell.HEIGHT);
    }

    function drawSized(dc, x, y, height) {
        drawValueSized(dc, x, y, current(), height);
    }

    function drawValueSized(dc, x, y, bpm, height) {
        var textY = y + 1;
        y += (height - ActivityCell.HEIGHT) / 2;
        dc.setColor(FaceTheme.foreground, FaceTheme.background);
        // Leave two pixels between the heart and a three-digit pulse.
        dc.fillRectangle(x + 2, y + 2, 5, 2);
        dc.fillRectangle(x + 11, y + 2, 5, 2);
        dc.fillRectangle(x + 1, y + 4, 7, 2);
        dc.fillRectangle(x + 10, y + 4, 7, 2);
        dc.fillRectangle(x, y + 6, 18, 4);
        for (var i = 1; i <= 8; i++) {
            dc.fillRectangle(x + i, y + 9 + i, 18 - 2 * i, 1);
        }
        var label = valid(bpm) ? bpm.format("%d") : "--";
        var right = x + ActivityCell.WIDTH - 2; // Leave space before the floors badge.
        var digitWidth = ActivityText.digitWidth(label, ActivityCell.WIDTH - 21, height);
        var textWidth = label.length() * (digitWidth + 1) - 1;
        dc.setColor(FaceTheme.foreground, Graphics.COLOR_TRANSPARENT);
        ActivityText.drawSized(dc, right - textWidth, textY, label, digitWidth, height - 2, 1);
    }
}
