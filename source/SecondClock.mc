import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

module SecondZone {
    // Stable IDs are stored in the app property. Coordinates identify the
    // timezone for Garmin's offline timezone and daylight-saving rules.
    const CITIES = [
        ["UTC", "UTC", 0.0, 0.0],
        ["Tbilisi", "Tbilisi", 41.72, 44.79],
        ["London", "London", 51.51, -0.13],
        ["Paris", "Paris", 48.86, 2.35],
        ["New York", "NYC", 40.71, -74.01],
        ["Los Angeles", "LA", 34.05, -118.24],
        ["Kolkata", "Kolkata", 22.57, 88.36],
        ["Tokyo", "Tokyo", 35.68, 139.69],
        ["Sydney", "Sydney", -33.87, 151.21]
    ];
    const PROPERTY_KEY = "secondZone";

    function selected() {
        var name = Application.Properties.getValue(PROPERTY_KEY);
        for (var i = 0; i < CITIES.size(); i++) {
            if (CITIES[i][0].equals(name)) { return i; }
        }
        return 0;
    }

    function menu() {
        var view = new WatchUi.Menu2({:title => "Second timezone"});
        for (var i = 0; i < CITIES.size(); i++) {
            view.addItem(new WatchUi.MenuItem(CITIES[i][0], null, i, null));
        }
        view.setFocus(selected());
        return [view, new ZoneDelegate()];
    }
}

class ZoneDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() { Menu2InputDelegate.initialize(); }

    function onSelect(item) {
        var index = item.getId() as Lang.Number;
        Application.Properties.setValue(SecondZone.PROPERTY_KEY, SecondZone.CITIES[index][0]);
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        WatchUi.requestUpdate();
    }
}

class SecondClock {
    private var index;
    private var location;
    private var hourKey;
    private var offsetSeconds;
    private var minuteKey;
    private var clockText;

    function initialize() { reload(); }

    function reload() {
        index = SecondZone.selected();
        var city = SecondZone.CITIES[index];
        location = index == 0 ? null : new Position.Location({
            :latitude => city[2], :longitude => city[3], :format => :degrees
        });
        hourKey = null;
        minuteKey = null;
    }

    function textAt(now) {
        var stamp = now.value();
        var minute = stamp / SkyTime.SECONDS_PER_MINUTE;
        if (minute == minuteKey) { return clockText; }
        minuteKey = minute;
        var hour = minute / SkyTime.MINUTES_PER_HOUR;
        if (hour != hourKey) {
            hourKey = hour;
            offsetSeconds = 0;
            if (location != null) {
                var localized = Gregorian.localMoment(location, now);
                offsetSeconds = localized == null ? null : localized.getOffset();
            }
        }
        clockText = "--:--";
        if (offsetSeconds != null) {
            var localMinute = (minute + offsetSeconds / SkyTime.SECONDS_PER_MINUTE
                + SkyTime.MINUTES_PER_DAY) % SkyTime.MINUTES_PER_DAY;
            clockText = (localMinute / SkyTime.MINUTES_PER_HOUR).format("%02d")
                + ":" + (localMinute % SkyTime.MINUTES_PER_HOUR).format("%02d");
        }
        return clockText;
    }

    function draw(dc, now) {
        dc.drawText(69, 6, Graphics.FONT_XTINY, SecondZone.CITIES[index][1], Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(69, 24, Graphics.FONT_TINY, textAt(now), Graphics.TEXT_JUSTIFY_CENTER);
    }
}
