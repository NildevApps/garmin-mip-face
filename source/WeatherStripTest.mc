import Toybox.Test;
import Toybox.Time;

(:test)
class ObservationFixture {
    var observationTime;
    function initialize(stamp) {
        observationTime = stamp == null ? null : new Time.Moment(stamp);
    }
}

(:test)
function weatherCachedObservation(logger) {
    var now = 1000000;
    var current = new ObservationFixture(now - 7200);
    Test.assert(!WeatherPolicy.fresh(current, now));
    Test.assert(WeatherPolicy.displayable(current, now));
    Test.assert(WeatherPolicy.displayable(new ObservationFixture(null), now));
    Test.assert(!WeatherPolicy.displayable(new ObservationFixture(now - 90000), now));
    Test.assert(!WeatherPolicy.displayable(null, now));
    return true;
}

(:test)
function weatherRainForecastFallback(logger) {
    var now = 1000000;
    var hours = [
        new ForecastFixture(now + 600, null, null, 10),
        new ForecastFixture(now + 4200, null, null, 60),
        new ForecastFixture(now + 7800, null, null, 20)
    ];
    Test.assertEqual(60, WeatherPolicy.rainPeak(hours, now));
    Test.assert(WeatherPolicy.rainPeak(null, now) == null);
    return true;
}

(:test)
function weatherDefaultSelection(logger) {
    var key = WeatherSettings.DEFAULT_KEY;
    var before = Toybox.Application.Properties.getValue(key);
    try {
        Toybox.Application.Properties.setValue(key, WeatherStrip.WATCH_TEMP);
        Test.assertEqual(WeatherStrip.WATCH_TEMP, WeatherSettings.normalReading());
        Toybox.Application.Properties.setValue(key, 99);
        Test.assertEqual(WeatherSettings.WIND, WeatherSettings.normalReading());
    } finally {
        Toybox.Application.Properties.setValue(key, before);
    }
    return true;
}

(:test)
class ForecastCounter extends WeatherStatus {
    var calls = 0;
    function initialize() { WeatherStatus.initialize(); }
    function forecast() {
        calls++;
        return null;
    }
}

(:test)
function forecastOnlyWhenNeeded(logger) {
    var key = WeatherStatusSettings.KEYS[0];
    var before = Toybox.Application.Properties.getValue(key);
    try {
        var weather = new WeatherStrip();
        weather.needsRainForecast = false;
        Toybox.Application.Properties.setValue(key, 1);
        var status = new ForecastCounter();
        weather.windy = true;
        status.update(900, weather);
        Test.assertEqual(0, status.calls);
        Toybox.Application.Properties.setValue(key, 0);
        status.reload();
        weather.windy = false;
        status.update(950, weather);
        Test.assertEqual(0, status.calls);
        weather.raining = true;
        status.update(1000, weather);
        status.reload();
        weather.windy = true;
        status.update(1599, weather);
        Test.assertEqual(1, status.calls);
        status.update(1600, weather);
        Test.assertEqual(2, status.calls);
        weather.raining = false;
        status.update(900, weather);
        Test.assertEqual(3, status.calls);
        weather.windy = false;
        weather.needsRainForecast = true;
        status.update(1500, weather);
        Test.assertEqual(4, status.calls);
    } finally {
        Toybox.Application.Properties.setValue(key, before);
    }
    return true;
}

(:test)
function weatherWindPriority(logger) {
    var values = [15.0, 20.0, 6.0, 80];
    var enabled = [true, true, true, true];
    Test.assertEqual(WeatherSettings.WIND,
        WeatherPolicy.choose(values, 20.0, enabled, WeatherSettings.WIND));
    return true;
}

(:test)
function weatherDisabledPriority(logger) {
    var values = [20.0, 6.0, 6.0, 80];
    var enabled = [false, true, true, true];
    Test.assertEqual(WeatherSettings.FEELS,
        WeatherPolicy.choose(values, 10.0, enabled, WeatherSettings.WIND));
    return true;
}

(:test)
function weatherBenchmarkThresholds(logger) {
    var enabled = [true, true, true, true];
    Test.assertEqual(WeatherSettings.FEELS,
        WeatherPolicy.choose([14.0, 23.0, 5.0, 50], 20.0, enabled, WeatherSettings.HUMIDITY));
    Test.assert(WeatherPolicy.choose([14.0, 22.9, 5.9, 75], 20.0, enabled, WeatherSettings.WIND) == null);
    Test.assertEqual(WeatherSettings.HUMIDITY,
        WeatherPolicy.choose([14.0, 20.0, 5.0, 80], 20.0, enabled, WeatherSettings.HUMIDITY));
    Test.assertEqual(WeatherSettings.HUMIDITY,
        WeatherPolicy.choose([14.0, 20.0, 5.0, 25], 20.0, enabled, WeatherSettings.HUMIDITY));
    return true;
}

(:test)
function weatherAllDisabledFallsBack(logger) {
    var enabled = [false, false, false, false];
    Test.assert(WeatherPolicy.choose([20.0, 23.0, 6.0, 80], 20.0, enabled, WeatherSettings.WIND) == null);
    return true;
}

(:test)
function weatherNullFieldsIgnored(logger) {
    var enabled = [true, true, true, true];
    Test.assert(WeatherPolicy.choose([null, null, null, null], null, enabled, WeatherSettings.WIND) == null);
    return true;
}

(:test)
function currentRainChance(logger) {
    var current = new ForecastFixture(1000000, null, null, 0);
    Test.assertEqual(0, WeatherPolicy.rainChance(current));
    current.precipitationChance = 100;
    Test.assertEqual(100, WeatherPolicy.rainChance(current));
    current.precipitationChance = 101;
    Test.assert(WeatherPolicy.rainChance(current) == null);
    current.precipitationChance = null;
    Test.assert(WeatherPolicy.rainChance(current) == null);
    return true;
}

(:test)
class StripFixture extends WeatherStrip {
    var readings;
    function initialize() { WeatherStrip.initialize(); readings = []; }
    function drawReading(dc, x, icon, text) {
        readings.add(text);
        return WeatherStrip.drawReading(dc, x, icon, text);
    }
}

(:test)
class WetObservation extends ForecastFixture {
    var observationTime;
    var temperature = -12;
    var feelsLikeTemperature = -12;
    var relativeHumidity = 100;
    function initialize(now) {
        ForecastFixture.initialize(now, 32, Toybox.Weather.CONDITION_RAIN, 100);
        observationTime = forecastTime;
    }
}

(:test)
class WetStatus extends WeatherStatus {
    var labels;
    function initialize() { WeatherStatus.initialize(); labels = []; }
    function forecast() {
        return [reliefHour(136000, 5, Toybox.Weather.CONDITION_RAIN, 100),
            reliefHour(139600, 5, Toybox.Weather.CONDITION_CLEAR, 0),
            reliefHour(143200, 5, Toybox.Weather.CONDITION_CLEAR, 0)];
    }
    function drawRelief(dc, weather, x, kind, text) {
        labels.add(text);
        WeatherStatus.drawRelief(dc, weather, x, kind, text);
    }
}

(:test)
function weatherDualCountdownAndOfflineCache(logger) {
    var key = WeatherPolicy.CACHE_KEY;
    var storage = Toybox.Application.Storage.getValue(key);
    var modeKey = WeatherStatusSettings.KEYS[0];
    var mode = Toybox.Application.Properties.getValue(modeKey);
    try {
        Toybox.Application.Properties.setValue(modeKey, 0);
        var dc = Toybox.Graphics.createBufferedBitmap({:width => 176, :height => 176}).get().getDc();
        var strip = new StripFixture();
        var status = new WetStatus();
        strip.refresh(100000, new WetObservation(100000));
        status.update(100000, strip);
        strip.draw(dc, 100000, status);
        Test.assertEqual(2, status.labels.size());
        Test.assertEqual("10h", status.labels[0]);
        Test.assertEqual("11h", status.labels[1]);
        Test.assertEqual(2, strip.readings.size());

        // Both active conditions remain visible even if one or both estimates expire.
        status.labels = [];
        status.relief(dc, 136000, strip);
        Test.assertEqual(2, status.labels.size());
        Test.assertEqual("--", status.labels[0]);
        Test.assertEqual("1h", status.labels[1]);
        status.labels = [];
        status.relief(dc, 139600, strip);
        Test.assertEqual(2, status.labels.size());
        Test.assertEqual("--", status.labels[0]);
        Test.assertEqual("--", status.labels[1]);

        strip = new StripFixture();
        strip.refresh(107200, null);
        Test.assert(!strip.windy && !strip.raining);
        strip.draw(dc, 107200, status);
        Test.assertEqual("-12°", strip.readings[0]);
        Test.assertEqual("100%", strip.readings[1]);
        strip.refresh(186401, null);
        strip.draw(dc, 186401, status);
        Test.assertEqual("--", strip.readings[3]);
    } finally {
        if (storage == null) { Toybox.Application.Storage.deleteValue(key); }
        else { Toybox.Application.Storage.setValue(key, storage); }
        Toybox.Application.Properties.setValue(modeKey, mode);
    }
    return true;
}
