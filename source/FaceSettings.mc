import Toybox.Application;
import Toybox.WatchUi;

module FaceSettings {
    function menu(face) {
        var view = new WatchUi.Menu2({:title => "Settings"});
        view.addItem(new WatchUi.MenuItem("Data fields", null, :dataRow, null));
        view.addItem(new WatchUi.ToggleMenuItem("Pressure alert", "Hour field", :pressureAlert,
            Application.Properties.getValue("pressureAlert"), null));
        view.addItem(new WatchUi.ToggleMenuItem("Weather strip", null, :showWeather,
            WeatherSettings.visible(), null));
        view.addItem(new WatchUi.MenuItem("Weather", null, :weather, null));
        view.addItem(new WatchUi.MenuItem("Second timezone", null, :secondZone, null));
        view.addItem(new WatchUi.ToggleMenuItem("Battery fill", null,
            :batteryFill, BatterySettings.enabled(), null));
        view.addItem(new WatchUi.ToggleMenuItem("Dark theme", null,
            :darkTheme, FaceTheme.enabled(), null));
        view.addItem(new WatchUi.ToggleMenuItem("Dark solar", "Small face",
            :darkSolar, FaceTheme.solarEnabled(), null));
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
        } else if (item.getId() == :pressureAlert) {
            Application.Properties.setValue("pressureAlert", (item as WatchUi.ToggleMenuItem).isEnabled());
            face.reloadSettings();
        } else if (item.getId() == :showWeather) {
            Application.Properties.setValue(WeatherSettings.SHOW_KEY,
                (item as WatchUi.ToggleMenuItem).isEnabled());
            face.reloadSettings();
            WatchUi.requestUpdate();
        } else if (item.getId() == :weather) {
            WeatherSettings.open();
        } else if (item.getId() == :secondZone) {
            var zoneMenu = SecondZone.menu();
            WatchUi.pushView(zoneMenu[0], zoneMenu[1], WatchUi.SLIDE_IMMEDIATE);
        } else if (item.getId() == :batteryFill) {
            // Native ToggleMenuItem changes state before the callback.
            var toggle = item as WatchUi.ToggleMenuItem;
            Application.Properties.setValue(BatterySettings.PROPERTY_KEY, toggle.isEnabled());
        } else if (item.getId() == :darkTheme) {
            Application.Properties.setValue(FaceTheme.PROPERTY_KEY,
                (item as WatchUi.ToggleMenuItem).isEnabled());
            face.reloadSettings();
            WatchUi.requestUpdate();
        } else if (item.getId() == :darkSolar) {
            Application.Properties.setValue(FaceTheme.SOLAR_KEY,
                (item as WatchUi.ToggleMenuItem).isEnabled());
            face.reloadSettings();
            WatchUi.requestUpdate();
        }
    }
}
