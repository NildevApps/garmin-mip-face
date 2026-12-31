import Toybox.Application;
import Toybox.WatchUi;

module FaceSettings {
    function menu(face) {
        var view = new WatchUi.Menu2({:title => "Settings"});
        view.addItem(new WatchUi.MenuItem("Data row", null, :dataRow, null));
        view.addItem(new WatchUi.MenuItem("Weather", null, :weather, null));
        view.addItem(new WatchUi.MenuItem("Footer", null, :footer, null));
        view.addItem(new WatchUi.MenuItem("Second timezone", null, :secondZone, null));
        view.addItem(new WatchUi.ToggleMenuItem("Battery fill", null,
            :batteryFill, BatterySettings.enabled(), null));
        return [view, new FaceSettingsDelegate(face)];
    }
}

class FaceSettingsDelegate extends WatchUi.Menu2InputDelegate {
    private var face;
    function initialize(watchFace) {
        Menu2InputDelegate.initialize();
        face = watchFace;
    }

    function onSelect(item) {
        if (item.getId() == :dataRow) {
            var editor = new TrainingEditor(face);
            WatchUi.pushView(editor, new TrainingEditorDelegate(editor), WatchUi.SLIDE_IMMEDIATE);
        } else if (item.getId() == :weather) {
            WeatherSettings.open();
        } else if (item.getId() == :footer) {
            FooterSettings.open();
        } else if (item.getId() == :secondZone) {
            var zoneMenu = SecondZone.menu();
            WatchUi.pushView(zoneMenu[0], zoneMenu[1], WatchUi.SLIDE_IMMEDIATE);
        } else if (item.getId() == :batteryFill) {
            // Native ToggleMenuItem changes state before the callback.
            var toggle = item as WatchUi.ToggleMenuItem;
            Application.Properties.setValue(BatterySettings.PROPERTY_KEY, toggle.isEnabled());
        }
    }
}
