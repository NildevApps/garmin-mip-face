import Toybox.Complications;
import Toybox.Math;
import Toybox.System;
import Toybox.SensorHistory;
import Toybox.Time;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.UserProfile;

module TrainingMetrics {
    enum { SINCE, RECOVERY, STRESS, WEEK, RESTING,
        DISTANCE, BODY, BODY_DELTA, OXYGEN, BREATH, SLEEP, HEART, CALORIES, DAILY, RUN, BIKE, RACE5, RACE10, HALF, MARATHON, GOLF, SECONDS, BATTERY, DAYS, NOTICES, ALARMS, PHONE, DND, EVENT, EMPTY }
    const PROPERTY_KEY = "trainingRow";
    const KEYS = ["since", "recovery", "stress", "week", "resting", "distance", "body", "bodyDelta", "ox", "breath", "sleep", "heart", "cal", "daily", "run", "bike", "race5", "race10", "half", "marathon", "golf", "seconds", "battery", "days", "notices", "alarms", "phone", "dnd", "event", "empty"];
    function title(id) {
        var names = Toybox.WatchUi.loadResource(Rez.Strings.FieldNames);
        var name = names.substring(id * 16, id * 16 + 16);
        return name.substring(0, name.find("_"));
    }

    // Eleven rows per icon, three hex digits per row, low bit on the left.
    function icon(id) {
        var icons = Toybox.WatchUi.loadResource(Rez.Strings.FieldIcons);
        return icons.substring(id * 33, id * 33 + 33);
    }

    function decode(value) {
        if (value != null) {
            var split = value.find(",");
            if (split != null) {
                var left = value.substring(0, split);
                var right = value.substring(split + 1, value.length());
                var pair = [null, null];
                for (var i = 0; i < KEYS.size(); i++) {
                    if (KEYS[i].equals(left)) { pair[0] = i; }
                    if (KEYS[i].equals(right)) { pair[1] = i; }
                }
                if (pair[0] != null && pair[1] != null && (pair[0] != pair[1] || pair[0] == EMPTY)) { return pair; }
            }
        }
        return [SINCE, RECOVERY];
    }

    function loadPair() {
        var fields = decode(Application.Properties.getValue(PROPERTY_KEY));
        var key = Application.Properties.getValue("hourMetric");
        var hour = DISTANCE;
        for (var i = 0; i < KEYS.size(); i++) {
            if (KEYS[i].equals(key)) { hour = i; break; }
        }
        fields.add(hour != fields[0] && hour != fields[1] ? hour : EMPTY);
        return fields;
    }

    function savePair(pair) {
        Application.Properties.setValue("hourMetric", KEYS[pair[2]]);
        Application.Properties.setValue(PROPERTY_KEY, KEYS[pair[0]] + "," + KEYS[pair[1]]);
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

    function distanceText(cm, miles) {
        var unit = miles ? "mi" : "km";
        if (cm == null || cm < 0) { return "--" + unit; }
        var distance = cm / (miles ? 160934.4 : 100000.0);
        var value = distance < 99.95 ? distance.format("%.1f") : weeklyText(Math.round(distance).toNumber());
        return value + unit;
    }

    function raceText(seconds) {
        if (seconds == null || seconds <= 0) { return "--"; }
        if (seconds < 3600) {
            return (seconds / 60).format("%d") + ":" + (seconds % 60).format("%02d");
        }
        var minutes = (seconds + 30) / 60;
        return (minutes / 60).format("%d") + "h" + (minutes % 60).format("%02d");
    }

    function eventText(value) {
        if (value == null) { return "--"; }
        var colon = value.find(":");
        if (colon == null || colon < 1 || colon > 2 || value.length() < colon + 3) { return "--"; }
        var h = value.substring(0, colon).toNumber();
        var m = value.substring(colon + 1, colon + 3).toNumber();
        if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) { return "--"; }
        var upper = value.toUpper();
        if (upper.find("PM") != null) { h = h % 12 + 12; }
        if (upper.find("AM") != null) { h %= 12; }
        return h.format("%02d") + ":" + m.format("%02d");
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

    function complication(type) {
        try {
            var data = Complications.getComplication(new Complications.Id(type));
            return data == null ? null : data.value;
        } catch (ex) {
            return null;
        }
    }

    function bodyChange(now) {
        var history = SensorHistory.getBodyBatteryHistory({
            :period => new Time.Duration(3900), :order => SensorHistory.ORDER_NEWEST_FIRST});
        if (history == null) { return "--"; }
        var first = history.next();
        if (first == null || first.data == null || now - first.when.value() > 600) { return "--"; }
        for (var sample = history.next(); sample != null; sample = history.next()) {
            if (sample.data != null && first.when.value() - sample.when.value() >= 3300) {
                var change = (first.data - sample.data).toNumber();
                return (change > 0 ? "+" : "") + change.format("%d");
            }
        }
        return "--";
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
        var value = null;
        switch (id) {
            case TrainingMetrics.EMPTY: return "";
            case TrainingMetrics.DISTANCE: return TrainingMetrics.distanceText(info == null ? null : info.distance,
                System.getDeviceSettings().distanceUnits == System.UNIT_STATUTE);
            case TrainingMetrics.SECONDS: return (now % 60).format("%02d");
            case TrainingMetrics.BODY: value = complication(Complications.COMPLICATION_TYPE_BODY_BATTERY); break;
            case TrainingMetrics.BODY_DELTA: return bodyChange(now);
            case TrainingMetrics.HEART: value = new HeartRateComplication().current(); break;
            case TrainingMetrics.OXYGEN: value = complication(Complications.COMPLICATION_TYPE_PULSE_OX); break;
            case TrainingMetrics.BREATH: value = complication(Complications.COMPLICATION_TYPE_RESPIRATION_RATE); break;
            case TrainingMetrics.SLEEP: value = complication(Complications.COMPLICATION_TYPE_SLEEP_SCORE); break;
            case TrainingMetrics.RUN: value = complication(Complications.COMPLICATION_TYPE_VO2MAX_RUN); break;
            case TrainingMetrics.BIKE: value = complication(Complications.COMPLICATION_TYPE_VO2MAX_BIKE); break;
            case TrainingMetrics.RACE5: return TrainingMetrics.raceText(complication(Complications.COMPLICATION_TYPE_RACE_PREDICTOR_5K));
            case TrainingMetrics.RACE10: return TrainingMetrics.raceText(complication(Complications.COMPLICATION_TYPE_RACE_PREDICTOR_10K));
            case TrainingMetrics.HALF: return TrainingMetrics.raceText(complication(Complications.COMPLICATION_TYPE_RACE_PREDICTOR_HALF_MARATHON));
            case TrainingMetrics.MARATHON: return TrainingMetrics.raceText(complication(Complications.COMPLICATION_TYPE_RACE_PREDICTOR_MARATHON));
            case TrainingMetrics.GOLF:
                var score = complication(Complications.COMPLICATION_TYPE_LAST_GOLF_ROUND_SCORE);
                if (score != null && score.find("(") != null) {
                    value = score.substring(0, score.find("(")).toNumber();
                }
                break;
            case TrainingMetrics.EVENT: return TrainingMetrics.eventText(complication(Complications.COMPLICATION_TYPE_CALENDAR_EVENTS));
            case TrainingMetrics.BATTERY: value = BatteryData.percentage(System.getSystemStats().battery); break;
            case TrainingMetrics.DAYS: return BatteryData.daysText(System.getSystemStats().batteryInDays);
            case TrainingMetrics.NOTICES: value = System.getDeviceSettings().notificationCount; break;
            case TrainingMetrics.ALARMS: value = System.getDeviceSettings().alarmCount; break;
            case TrainingMetrics.PHONE: return System.getDeviceSettings().phoneConnected ? "1" : "0";
            case TrainingMetrics.DND: return System.getDeviceSettings().doNotDisturb ? "1" : "0";
            case TrainingMetrics.CALORIES: value = info == null ? null : info.calories; break;
            case TrainingMetrics.DAILY: value = info == null || info.activeMinutesDay == null ? null : info.activeMinutesDay.total; break;
        }
        if (value != null) { return TrainingMetrics.weeklyText(Math.round(value).toNumber()); }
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
        drawSized(dc, x, y, pair, focus, info, now, ActivityCell.WIDTH, ActivityCell.HEIGHT);
    }

    function drawSized(dc, x, y, pair, focus, info, now, width, height) {
        for (var slot = 0; slot < 2; slot++) {
            var id = pair[slot];
            drawFieldSized(dc, x + slot * (width + 1), y, id,
                label(id, info, now), slot == focus, false, width, height);
        }
    }

    function drawCell(dc, x, y, id, text, selected) {
        drawField(dc, x, y, id, text, selected, false);
    }

    function drawField(dc, x, y, id, text, selected, hour) {
        var width = hour ? 35 : ActivityCell.WIDTH;
        var height = hour ? 16 : ActivityCell.HEIGHT;
        drawFieldSized(dc, x, y, id, text, selected, hour, width, height);
    }

    function drawFieldSized(dc, x, y, id, text, selected, hour, width, height) {
        var boldHeight = height > ActivityCell.HEIGHT ? 18 : BoldDigits.HEIGHT;
        dc.setColor(FaceTheme.foreground, FaceTheme.background);
        if (selected) {
            dc.fillRectangle(x, y, width, height);
            dc.setColor(FaceTheme.background, FaceTheme.foreground);
        }
        if (id == TrainingMetrics.EMPTY) { return; }
        if (id == TrainingMetrics.SECONDS || id == TrainingMetrics.DISTANCE) {
            if (id == TrainingMetrics.SECONDS) {
                ActivityText.drawSecondsSized(dc, x, y, text, hour, width, height);
            } else if (hour) {
                ActivityText.drawHourDistance(dc, x, y, text);
            } else {
                BoldDigits.drawSized(dc, x + (width - BoldDigits.width(text)) / 2, y + (height - boldHeight) / 2, text, boldHeight);
            }
            return;
        }
        var compact = hour || id == TrainingMetrics.DAYS ||
            (text.length() > 3 && (id != TrainingMetrics.WEEK || width < ActivityCell.WIDTH));
        var digitWidth = compact ? 8 : ActivityText.digitWidth(text, width - 16, height);
        var textWidth = compact ? BoldDigits.width(text) : text.length() * (digitWidth + 1) - 1;
        var left = x + width - 1 - textWidth;
        var sourceWidth = id == TrainingMetrics.WEEK ? 6 : 11;
        var iconWidth = sourceWidth == 6 ? 9 : height - 2;
        if (hour) { iconWidth = 11; }
        if (iconWidth > left - x - 2) { iconWidth = left - x - 2; }
        var iconX = x + (left - x - iconWidth) / 2;
        var glyph = TrainingMetrics.icon(id);
        var size = hour ? 13 : height - 2;
        for (var row = 0; row < size; row++) {
            var pos = (row * 11 / size) * 3;
            var bits = glyph.substring(pos, pos + 3).toNumberWithBase(16);
            for (var col = 0; col < iconWidth; col++) {
                if ((bits & (1 << (col * sourceWidth / iconWidth))) != 0) { dc.drawPoint(iconX + col, y + 1 + row); }
            }
        }
        if (compact) { BoldDigits.drawSized(dc, left, y + (height - boldHeight) / 2, text, boldHeight); }
        else { ActivityText.drawSized(dc, left, y + 1, text, digitWidth, height - 2, 1); }
    }
}
