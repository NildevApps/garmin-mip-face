import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

module WeatherSettings {
    enum { WIND, FEELS, UV, HUMIDITY }
    const KEYS = ["weatherWind", "weatherFeels", "weatherUv", "weatherHumidity"];
    const NAMES = ["Wind", "Feels-like", "UV index", "Humidity"];
    const PRIORITY = "weatherPriority";

    function priority() {
        var key = Application.Properties.getValue(PRIORITY);
        for (var i = 0; i < KEYS.size(); i++) {
            if (KEYS[i].equals(key)) { return i; }
        }
        return WIND;
    }

    function enabled(id) {
        return Application.Properties.getValue(KEYS[id]) != false;
    }

    function open() {
        var view = new WatchUi.Menu2({:title => "Weather"});
        var first = new WatchUi.MenuItem("Top priority", NAMES[priority()], :priority, null);
        view.addItem(first);
        for (var i = 0; i < KEYS.size(); i++) {
            view.addItem(new WatchUi.ToggleMenuItem(NAMES[i], WeatherPolicy.BENCHMARKS[i],
                i, enabled(i), null));
        }
        WatchUi.pushView(view, new WeatherOptionsDelegate(first), WatchUi.SLIDE_IMMEDIATE);
    }
}

class WeatherOptionsDelegate extends WatchUi.Menu2InputDelegate {
    private var priorityItem;

    function initialize(item) {
        Menu2InputDelegate.initialize();
        priorityItem = item;
    }

    function onSelect(item) {
        var id = item.getId();
        if (id == :priority) {
            var view = new WatchUi.Menu2({:title => "Top priority"});
            for (var i = 0; i < WeatherSettings.KEYS.size(); i++) {
                view.addItem(new WatchUi.MenuItem(WeatherSettings.NAMES[i], null, i, null));
            }
            view.setFocus(WeatherSettings.priority());
            WatchUi.pushView(view, new WeatherPriorityDelegate(priorityItem), WatchUi.SLIDE_IMMEDIATE);
        } else {
            var index = id as Lang.Number;
            Application.Properties.setValue(WeatherSettings.KEYS[index],
                (item as WatchUi.ToggleMenuItem).isEnabled());
        }
    }
}

class WeatherPriorityDelegate extends WatchUi.Menu2InputDelegate {
    private var parentItem;

    function initialize(item) {
        Menu2InputDelegate.initialize();
        parentItem = item;
    }

    function onSelect(item) {
        var id = item.getId() as Lang.Number;
        Application.Properties.setValue(WeatherSettings.PRIORITY, WeatherSettings.KEYS[id]);
        parentItem.setSubLabel(WeatherSettings.NAMES[id]);
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        WatchUi.requestUpdate();
    }
}
