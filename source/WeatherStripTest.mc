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
class ForecastCounter extends Footer {
    var calls = 0;
    function initialize() { Footer.initialize(); }
    function forecast() {
        calls++;
        return null;
    }
}

(:test)
function forecastOnlyWhenNeeded(logger) {
    var key = FooterSettings.KEYS[0];
    var before = Toybox.Application.Properties.getValue(key);
    try {
        var weather = new WeatherStrip();
        weather.needsRainForecast = false;
        Toybox.Application.Properties.setValue(key, 1);
        var footer = new ForecastCounter();
        weather.windy = true;
        footer.update(900, weather);
        Test.assertEqual(0, footer.calls);
        Toybox.Application.Properties.setValue(key, 0);
        footer.reload();
        weather.windy = false;
        footer.update(950, weather);
        Test.assertEqual(0, footer.calls);
        weather.raining = true;
        footer.update(1000, weather);
        footer.reload();
        weather.windy = true;
        footer.update(1599, weather);
        Test.assertEqual(1, footer.calls);
        footer.update(1600, weather);
        Test.assertEqual(2, footer.calls);
        weather.raining = false;
        footer.update(900, weather);
        Test.assertEqual(3, footer.calls);
        weather.windy = false;
        weather.needsRainForecast = true;
        footer.update(1500, weather);
        Test.assertEqual(4, footer.calls);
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
