import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

module FooterSettings {
    const KEYS = ["footerMode", "reliefPriority", "reliefFormat", "footerFallback"];
    const TITLES = ["Footer mode", "Relief priority", "Single relief time", "Calm weather"];
    const OPTIONS = [["Adaptive", "Pressure", "Elevation"], ["Wind", "Rain"],
        ["Local clock", "Countdown"], ["Pressure", "Elevation"]];

    function selected(group) {
        var value = Application.Properties.getValue(KEYS[group]);
        return value != null && value >= 0 && value < OPTIONS[group].size() ? value : 0;
    }

    function open() {
        var view = new WatchUi.Menu2({:title => "Footer"});
        for (var i = 0; i < KEYS.size(); i++) {
            view.addItem(new WatchUi.MenuItem(TITLES[i], OPTIONS[i][selected(i)], i, null));
        }
        WatchUi.pushView(view, new FooterOptionsDelegate(), WatchUi.SLIDE_IMMEDIATE);
    }
}

class FooterOptionsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() { Menu2InputDelegate.initialize(); }

    function onSelect(item) {
        var group = item.getId() as Lang.Number;
        var view = new WatchUi.Menu2({:title => FooterSettings.TITLES[group]});
        var choices = FooterSettings.OPTIONS[group];
        for (var i = 0; i < choices.size(); i++) {
            view.addItem(new WatchUi.MenuItem(choices[i], null, i, null));
        }
        view.setFocus(FooterSettings.selected(group));
        WatchUi.pushView(view, new FooterChoiceDelegate(item, group), WatchUi.SLIDE_IMMEDIATE);
    }
}

class FooterChoiceDelegate extends WatchUi.Menu2InputDelegate {
    private var parent;
    private var group;

    function initialize(item, index) {
        Menu2InputDelegate.initialize();
        parent = item;
        group = index;
    }

    function onSelect(item) {
        var value = item.getId() as Lang.Number;
        Application.Properties.setValue(FooterSettings.KEYS[group], value);
        parent.setSubLabel(FooterSettings.OPTIONS[group][value]);
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        WatchUi.requestUpdate();
    }
}
