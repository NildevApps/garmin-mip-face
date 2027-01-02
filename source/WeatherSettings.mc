import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

module WeatherSettings {
    enum { WIND, FEELS, UV, HUMIDITY }
    const KEYS = ["weatherWind", "weatherFeels", "weatherUv", "weatherHumidity"];
    const NAMES = ["Wind km/h", "Feels-like", "UV index", "Humidity", "Watch temp"];
    const DEFAULT_KEY = "weatherDefault";
    const PRIORITY = "weatherPriority";
    const SHOW_KEY = "showWeather";

    function visible() {
        return Application.Properties.getValue(SHOW_KEY) != false;
    }

    function normalReading() {
        var id = Application.Properties.getValue(DEFAULT_KEY);
        return id != null && id >= 0 && id < NAMES.size() ? id : WIND;
    }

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
        view.addItem(new WatchUi.MenuItem("Top priority", NAMES[priority()], :priority, null));
        view.addItem(new WatchUi.MenuItem("Default", NAMES[normalReading()], :normal, null));
        WeatherStatusSettings.addItems(view);
        for (var i = 0; i < KEYS.size(); i++) {
            view.addItem(new WatchUi.ToggleMenuItem(NAMES[i], WeatherPolicy.BENCHMARKS[i],
                i, enabled(i), null));
        }
        WatchUi.pushView(view, new WeatherOptionsDelegate(), WatchUi.SLIDE_IMMEDIATE);
    }
}

class WeatherOptionsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item) {
        var id = item.getId();
        var group = WeatherStatusSettings.groupFor(id);
        if (id == :priority || id == :normal) {
            var normal = id == :normal;
            var view = new WatchUi.Menu2({:title => item.getLabel()});
            var count = normal ? WeatherSettings.NAMES.size() : WeatherSettings.KEYS.size();
            for (var i = 0; i < count; i++) {
                view.addItem(new WatchUi.MenuItem(WeatherSettings.NAMES[i], null, i, null));
            }
            view.setFocus(normal ? WeatherSettings.normalReading() : WeatherSettings.priority());
            WatchUi.pushView(view, new WeatherChoiceDelegate(item), WatchUi.SLIDE_IMMEDIATE);
        } else if (group != null) {
            WeatherStatusSettings.open(item, group);
        } else {
            var index = id as Lang.Number;
            Application.Properties.setValue(WeatherSettings.KEYS[index],
                (item as WatchUi.ToggleMenuItem).isEnabled());
        }
    }
}

class WeatherChoiceDelegate extends WatchUi.Menu2InputDelegate {
    private var parentItem;

    function initialize(item) {
        Menu2InputDelegate.initialize();
        parentItem = item;
    }

    function onSelect(item) {
        var id = item.getId() as Lang.Number;
        if (parentItem.getId() == :normal) {
            Application.Properties.setValue(WeatherSettings.DEFAULT_KEY, id);
        } else {
            Application.Properties.setValue(WeatherSettings.PRIORITY, WeatherSettings.KEYS[id]);
        }
        parentItem.setSubLabel(WeatherSettings.NAMES[id]);
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        WatchUi.requestUpdate();
    }
}
