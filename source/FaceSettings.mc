import Toybox.Application;
import Toybox.WatchUi;

module FaceSettings {
    function menu() {
        var view = new WatchUi.Menu2({:title => "Settings"});
        view.addItem(new WatchUi.MenuItem("Second timezone", null, :secondZone, null));
        view.addItem(new WatchUi.ToggleMenuItem("Battery fill", null,
            :batteryFill, BatterySettings.enabled(), null));
        return [view, new FaceSettingsDelegate()];
    }
}

class FaceSettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() { Menu2InputDelegate.initialize(); }

    function onSelect(item) {
        if (item.getId() == :secondZone) {
            var zoneMenu = SecondZone.menu();
            WatchUi.pushView(zoneMenu[0], zoneMenu[1], WatchUi.SLIDE_IMMEDIATE);
        } else if (item.getId() == :batteryFill) {
            // Native ToggleMenuItem changes state before the callback.
            var toggle = item as WatchUi.ToggleMenuItem;
            Application.Properties.setValue(BatterySettings.PROPERTY_KEY, toggle.isEnabled());
        }
    }
}
