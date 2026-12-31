import Toybox.Application;
import Toybox.Test;
import Toybox.Time;

(:test)
function secondZoneTimes(logger) {
    var previous = Application.Properties.getValue(SecondZone.PROPERTY_KEY);
    try {
        var clock = new SecondClock();
        var before = new Time.Moment(1774745940); // 2026-03-29 00:59 UTC
        var after = new Time.Moment(1774746000);  // London switches to BST
        Application.Properties.setValue(SecondZone.PROPERTY_KEY, "UTC");
        clock.reload();
        Test.assertEqual("00:59", clock.textAt(before));
        Application.Properties.setValue(SecondZone.PROPERTY_KEY, "London");
        clock.reload();
        Test.assertEqual("00:59", clock.textAt(before));
        Test.assertEqual("02:00", clock.textAt(after));
        Application.Properties.setValue(SecondZone.PROPERTY_KEY, "Kolkata");
        var reopened = new SecondClock();
        Test.assertEqual("06:30", reopened.textAt(after));
        Application.Properties.setValue(SecondZone.PROPERTY_KEY, "New York");
        clock.reload();
        Test.assertEqual("21:00", clock.textAt(after));
    } finally {
        Application.Properties.setValue(SecondZone.PROPERTY_KEY, previous);
    }
    return true;
}
