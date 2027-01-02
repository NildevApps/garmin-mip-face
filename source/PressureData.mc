import Toybox.Application;
import Toybox.Complications;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.Time;

module PressurePolicy {
    const WINDOW = 3 * 3600;
    const SAMPLE_INTERVAL = 15 * 60;

    function change(samples, now, pressure) {
        if (pressure == null) { return null; }
        var target = now - WINDOW;
        var closest = null;
        var distance = SAMPLE_INTERVAL + 1;
        for (var i = 0; i < samples.size(); i++) {
            var offset = (samples[i][0] - target).abs();
            if (offset < distance) { closest = samples[i][1]; distance = offset; }
        }
        if (closest == null) { return null; }
        return pressure - closest;
    }

    function direction(delta) {
        if (delta == null) { return null; }
        return delta > 100 ? 1 : (delta < -100 ? -1 : 0);
    }
}

class PressureData {
    const STORAGE_KEY = "seaLevelPressureHistory";
    private var samples;
    private var checkedAt;
    private var elevationCheckedAt;
    var pressure;
    var trend;
    var delta;
    var elevation;

    function initialize() {
        samples = Application.Storage.getValue(STORAGE_KEY);
        if (samples == null) { samples = []; }
    }

    function readPressure() {
        if (Toybox has :Complications && Complications has :getComplication &&
            Complications has :COMPLICATION_TYPE_SEA_LEVEL_PRESSURE) {
            try {
                var id = new Complications.Id(Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE);
                var item = Complications.getComplication(id);
                if (item != null && item.value != null && item.value > 0) { return item.value; }
            } catch (e) {
                // The native complication may not be available on this device.
            }
        }
        return null;
    }

    function update(now) {
        if (checkedAt != null && now >= checkedAt && now - checkedAt < 300) { return; }
        checkedAt = now;
        pressure = readPressure();
        trend = null;
        delta = null;
        if (pressure != null) {
            // Keep a short history of a single, explicitly sea-level source.
            var recent = [];
            for (var i = 0; i < samples.size(); i++) {
                if (samples[i][0] <= now && now - samples[i][0] <= PressurePolicy.WINDOW + PressurePolicy.SAMPLE_INTERVAL) {
                    recent.add(samples[i]);
                }
            }
            delta = PressurePolicy.change(recent, now, pressure);
            trend = PressurePolicy.direction(delta);
            if (recent.size() == 0 || now - recent[recent.size() - 1][0] >= PressurePolicy.SAMPLE_INTERVAL) {
                recent.add([now, pressure]);
                Application.Storage.setValue(STORAGE_KEY, recent);
            }
            samples = recent;
        }
    }

    function updateElevation(now) {
        if (elevationCheckedAt != null && now >= elevationCheckedAt && now - elevationCheckedAt < 300) { return; }
        elevationCheckedAt = now;
        elevation = null;
        if (Toybox has :SensorHistory && SensorHistory has :getElevationHistory) {
            var history = SensorHistory.getElevationHistory({:period => new Time.Duration(1800), :order => SensorHistory.ORDER_NEWEST_FIRST});
            var sample = history == null ? null : history.next();
            if (sample != null) { elevation = sample.data; }
        }
    }

    function alert(enabled) {
        if (!enabled || trend == null || trend == 0) { return null; }
        return Math.round(delta / 100.0).toNumber();
    }

    function pressureText() {
        return pressure == null ? "--" : Math.round(pressure / 100.0).format("%d");
    }

    function elevationText() {
        return elevation == null ? "--" : Math.round(elevation).format("%d") + "m";
    }
}
