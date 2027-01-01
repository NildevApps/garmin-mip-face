import Toybox.Application;
import Toybox.Graphics;
import Toybox.UserProfile;

module TrainingMetrics {
    enum { SINCE, RECOVERY, STRESS, WEEK, RESTING }
    enum { KEY, TITLE, ICON_WIDTH, WIDEST, GLYPH }
    const PROPERTY_KEY = "trainingRow";
    // Stable property ID, editor title, icon width, widest label and row masks.
    // Bit zero is the leftmost pixel. The stopwatch has two motion trails.
    const ITEMS = [
        ["since", "Since workout", 11, "59m",
            [240,1632,1528,780,1156,1095,1124,1031,1548,792,496]],
        ["recovery", "Recovery left", 11, "99h",
            [1022,260,508,248,112,32,80,136,292,508,1022]],
        ["stress", "Stress", 11, "100",
            [128,128,192,200,200,1879,80,80,48,32,32]],
        ["week", "Weekly minutes", 6, "9999",
            [56,28,28,14,63,63,28,28,14,6,3]],
        ["resting", "Avg resting HR", 11, "254",
            [0,462,1023,1023,510,252,120,48,0,1023,1023]]
    ];

    function scaledIconWidth(width) { return width == 6 ? 9 : ActivityCell.ICON_SIZE; }

    function decode(value) {
        if (value != null) {
            var split = value.find(",");
            if (split != null) {
                var left = value.substring(0, split);
                var right = value.substring(split + 1, value.length());
                var pair = [null, null];
                for (var i = 0; i < ITEMS.size(); i++) {
                    if (ITEMS[i][KEY].equals(left)) { pair[0] = i; }
                    if (ITEMS[i][KEY].equals(right)) { pair[1] = i; }
                }
                if (pair[0] != null && pair[1] != null && pair[0] != pair[1]) { return pair; }
            }
        }
        return [SINCE, RECOVERY];
    }

    function loadPair() {
        return decode(Application.Properties.getValue(PROPERTY_KEY));
    }

    function savePair(pair) {
        Application.Properties.setValue(PROPERTY_KEY, ITEMS[pair[0]][KEY] + "," + ITEMS[pair[1]][KEY]);
    }

    function hoursText(hours) {
        if (hours == null || hours < 0) { return "--"; }
        if (hours < 100) { return hours.format("%d") + "h"; }
        if (hours >= 2400) { return "99+"; }
        return (hours / 24).format("%d") + "d";
    }

    function elapsedText(seconds) {
        if (seconds == null || seconds < 0) { return "--"; }
        if (seconds < 3600) { return (seconds / 60).format("%d") + "m"; }
        return hoursText(seconds / 3600);
    }

    function weeklyText(minutes) {
        if (minutes == null || minutes < 0) { return "--"; }
        if (minutes < 10000) { return minutes.format("%d"); }
        return minutes >= 100000 ? "99k+" : (minutes / 1000).format("%d") + "k+";
    }

    function latestEnd(history, now) {
        if (history == null) { return null; }
        // The iterator need not be newest first. Compare completed activities
        // by end time, including sessions that crossed local midnight.
        var latest = null;
        for (var a = history.next(); a != null; a = history.next()) {
            if (a.startTime == null || a.duration == null) { continue; }
            var start = a.startTime.value();
            var duration = a.duration.value();
            if (duration <= 0 || start > now || duration > now - start) { continue; }
            var end = start + duration;
            if (latest == null || end > latest) { latest = end; }
        }
        return latest;
    }
}

class TrainingRow {
    private var lastScan;
    private var workoutEnd;
    private var avgResting;
    private var lastProfile;

    function initialize() {}

    function refresh() {
        lastScan = null;
        lastProfile = null;
    }

    function label(id, info, now) {
        if (id == TrainingMetrics.SINCE) {
            if (!(Toybox has :UserProfile && UserProfile has :getUserActivityHistory)) { return "--"; }
            // Scan on return to the face, then at most once every five minutes.
            if (lastScan == null || now < lastScan || now - lastScan >= 300) {
                workoutEnd = TrainingMetrics.latestEnd(UserProfile.getUserActivityHistory(), now);
                lastScan = now;
            }
            return TrainingMetrics.elapsedText(workoutEnd == null ? null : now - workoutEnd);
        }
        if (id == TrainingMetrics.RESTING) {
            if (!(Toybox has :UserProfile && UserProfile has :getProfile)) { return "--"; }
            if (lastProfile == null || now < lastProfile || now - lastProfile >= 3600) {
                var profile = UserProfile.getProfile();
                avgResting = (profile != null && profile has :averageRestingHeartRate)
                    ? profile.averageRestingHeartRate : null;
                lastProfile = now;
            }
            return avgResting != null && avgResting > 0 && avgResting < 255
                ? avgResting.format("%d") : "--";
        }
        if (info == null) { return "--"; }
        if (id == TrainingMetrics.RECOVERY && info has :timeToRecovery) {
            return TrainingMetrics.hoursText(info.timeToRecovery);
        }
        if (id == TrainingMetrics.STRESS && info has :stressScore) {
            var score = info.stressScore;
            return score != null && score >= 0 && score <= 100 ? score.format("%d") : "--";
        }
        if (id == TrainingMetrics.WEEK && info has :activeMinutesWeek && info.activeMinutesWeek != null) {
            return TrainingMetrics.weeklyText(info.activeMinutesWeek.total);
        }
        return "--";
    }

    function draw(dc, x, y, pair, focus, info, now) {
        for (var slot = 0; slot < 2; slot++) {
            var id = pair[slot];
            drawCell(dc, x + slot * (ActivityCell.WIDTH + 1), y, id,
                label(id, info, now), slot == focus);
        }
        dc.fillRectangle(x + ActivityCell.WIDTH, y, 1, ActivityCell.HEIGHT);
    }

    function drawCell(dc, x, y, id, text, selected) {
        var item = TrainingMetrics.ITEMS[id];
        var left = x + ActivityCell.WIDTH - 1 - ActivityText.width(text);
        var sourceWidth = item[TrainingMetrics.ICON_WIDTH];
        var iconWidth = TrainingMetrics.scaledIconWidth(sourceWidth);
        var iconX = x + (left - x - iconWidth) / 2;
        if (selected) {
            dc.fillRectangle(x, y, ActivityCell.WIDTH, ActivityCell.HEIGHT);
        }
        dc.setColor(selected ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var glyph = item[TrainingMetrics.GLYPH];
        for (var row = 0; row < ActivityCell.ICON_SIZE; row++) {
            var bits = glyph[row * glyph.size() / ActivityCell.ICON_SIZE];
            for (var col = 0; col < iconWidth; col++) {
                if ((bits & (1 << (col * sourceWidth / iconWidth))) != 0) { dc.drawPoint(iconX + col, y + 1 + row); }
            }
        }
        ActivityText.draw(dc, left, y + 1, text);
        if (selected) { dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK); }
    }
}
