import Toybox.Test;
import Toybox.Time;
import Toybox.Weather;

class ForecastFixture {
    var forecastTime;
    var windSpeed;
    var condition;
    var precipitationChance;

    function initialize(stamp, kmh, weatherCondition, chance) {
        forecastTime = new Time.Moment(stamp);
        windSpeed = kmh == null ? null : kmh / 3.6;
        condition = weatherCondition;
        precipitationChance = chance;
    }
}

function reliefHour(stamp, kmh, condition, chance) {
    return new ForecastFixture(stamp, kmh, condition, chance);
}

(:test)
function reliefTwoHours(logger) {
    var now = 1000000;
    var hours = [reliefHour(now + 3600, 10.0, Weather.CONDITION_RAIN, 40),
        reliefHour(now + 7200, 14.0, Weather.CONDITION_RAIN, 40),
        reliefHour(now + 10800, 10.0, Weather.CONDITION_CLEAR, 29),
        reliefHour(now + 14400, 9.0, Weather.CONDITION_CLEAR, 20)];
    Test.assertEqual(now + 10800, ReliefPolicy.estimate(hours, now, ReliefPolicy.WIND));
    Test.assertEqual(now + 10800, ReliefPolicy.estimate(hours, now, ReliefPolicy.RAIN));
    return true;
}

(:test)
function reliefRejectsInterruptedHours(logger) {
    var now = 1000000;
    var hours = [reliefHour(now + 3600, 11.0, Weather.CONDITION_CLEAR, 10),
        reliefHour(now + 10800, 11.0, Weather.CONDITION_CLEAR, 10),
        reliefHour(now + 14400, null, null, null),
        reliefHour(now + 18000, 12.1, Weather.CONDITION_CLEAR, 30)];
    Test.assert(ReliefPolicy.estimate(hours, now, ReliefPolicy.WIND) == null);
    Test.assert(ReliefPolicy.estimate(hours, now, ReliefPolicy.RAIN) == null);
    return true;
}

(:test)
function reliefCountdownRoundUp(logger) {
    Test.assertEqual("3h", ReliefPolicy.countdown(10001, 1000));
    Test.assertEqual("--", ReliefPolicy.countdown(1000, 1000));
    Test.assertEqual(true, ReliefPolicy.rainy(Weather.CONDITION_DRIZZLE));
    Test.assert(ReliefPolicy.rainy(Weather.CONDITION_UNKNOWN) == null);
    Test.assert(!ReliefPolicy.windBelow(12.0 / 3.6, ReliefPolicy.WIND_RELIEF));
    Test.assert(ReliefPolicy.windBelow(11.9 / 3.6, ReliefPolicy.WIND_RELIEF));
    return true;
}

(:test)
function pressureThreeHourTrend(logger) {
    var now = 1000000;
    var samples = [[now - 10800, 101800.0], [now - 7200, 101700.0]];
    var data = new PressureData();
    data.delta = PressurePolicy.change(samples, now, 101490.0);
    data.trend = PressurePolicy.direction(data.delta);
    Test.assertEqual(-3, data.alert(true));
    Test.assert(data.alert(false) == null);
    data.trend = 0;
    Test.assert(data.alert(true) == null);
    Test.assertEqual(-1, PressurePolicy.direction(PressurePolicy.change(samples, now, 101699.0)));
    Test.assertEqual(0, PressurePolicy.direction(PressurePolicy.change(samples, now, 101900.0)));
    Test.assertEqual(1, PressurePolicy.direction(PressurePolicy.change(samples, now, 101901.0)));
    Test.assert(PressurePolicy.direction(PressurePolicy.change([[now - 7200, 100000.0]], now, 100200.0)) == null);
    return true;
}
