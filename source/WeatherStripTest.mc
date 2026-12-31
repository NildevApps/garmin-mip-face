import Toybox.Test;
import Toybox.Time;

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
function weatherRainPeakValid(logger) {
    var now = 1000000;
    var hours = [
        new ForecastFixture(now + 600, null, null, 40),
        new ForecastFixture(now + 4200, null, null, 55),
        new ForecastFixture(now + 7800, null, null, 70)
    ];
    Test.assertEqual(70, WeatherPolicy.rainPeak(hours, now));
    return true;
}

(:test)
function weatherRainPeakRejectsDiscontinuity(logger) {
    var now = 1000000;
    var hours = [
        new ForecastFixture(now + 600, null, null, 40),
        new ForecastFixture(now + 4200, null, null, 55),
        new ForecastFixture(now + 8000, null, null, 70)
    ];
    Test.assert(WeatherPolicy.rainPeak(hours, now) == null);
    return true;
}
