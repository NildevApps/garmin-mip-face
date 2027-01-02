import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

module WeatherStatusSettings {
    // Keep the saved property IDs from the original footer settings.
    const KEYS = ["footerMode", "reliefFormat", "footerFallback"];
    const IDS = [:statusMode, :reliefFormat, :calmWeather];
    const TITLES = ["Status mode", "Single relief time", "Calm weather"];
    const OPTIONS = [["Adaptive", "Pressure", "Elevation"],
        ["Local clock", "Countdown"], ["Pressure", "Elevation"]];

    function selected(group) {
        var value = Application.Properties.getValue(KEYS[group]);
        return value != null && value >= 0 && value < OPTIONS[group].size() ? value : 0;
    }

    function addItems(view) {
        for (var i = 0; i < KEYS.size(); i++) {
            view.addItem(new WatchUi.MenuItem(TITLES[i], OPTIONS[i][selected(i)], IDS[i], null));
        }
    }

    function open(item, group) {
        var view = new WatchUi.Menu2({:title => TITLES[group]});
        var choices = OPTIONS[group];
        for (var i = 0; i < choices.size(); i++) {
            view.addItem(new WatchUi.MenuItem(choices[i], null, i, null));
        }
        view.setFocus(selected(group));
        WatchUi.pushView(view, new WeatherStatusChoiceDelegate(item, group), WatchUi.SLIDE_IMMEDIATE);
    }

    function groupFor(id) {
        for (var i = 0; i < IDS.size(); i++) {
            if (IDS[i] == id) { return i; }
        }
        return null;
    }
}

class WeatherStatusChoiceDelegate extends WatchUi.Menu2InputDelegate {
    private var parent;
    private var group;

    function initialize(item, index) {
        Menu2InputDelegate.initialize();
        parent = item;
        group = index;
    }

    function onSelect(item) {
        var value = item.getId() as Lang.Number;
        Application.Properties.setValue(WeatherStatusSettings.KEYS[group], value);
        parent.setSubLabel(WeatherStatusSettings.OPTIONS[group][value]);
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        WatchUi.requestUpdate();
    }
}
