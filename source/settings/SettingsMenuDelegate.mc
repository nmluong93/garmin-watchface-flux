// Purpose: Handles the on-watch settings menu: toggles on/off items, opens option lists.
// CLAUDE.md ref: Section 2.3 — writes go through SettingsManager, then the view reloads.

import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _settings as SettingsManager;

    // Inputs: the SettingsManager that saves changes.
    function initialize(settings as SettingsManager) {
        Menu2InputDelegate.initialize();
        _settings = settings;
    }

    // Toggle items save at once; list items open a menu of their options.
    function onSelect(item as WatchUi.MenuItem) as Void {
        var settingId = item.getId() as Number;
        if (item instanceof WatchUi.ToggleMenuItem) {
            _settings.setSettingValue(settingId, item.isEnabled() ? 1 : 0);
            notifySettingsChanged();
            return;
        }

        var options = SettingsMenu.getOptions(settingId);
        var current = _settings.getSettingValue(settingId);
        var menu = new WatchUi.Menu2({:title => item.getLabel()});
        var focus = 0;
        for (var i = 0; i < options.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(
                SettingsMenu.getOptionLabel(settingId, options[i]), null, options[i], {}));
            if (options[i] == current) { focus = i; }
        }
        menu.setFocus(focus);
        WatchUi.pushView(menu, new OptionMenuDelegate(_settings, settingId, item),
            WatchUi.SLIDE_LEFT);
    }

    // Tell the running watch face to reload settings and redraw.
    static function notifySettingsChanged() as Void {
        Application.getApp().onSettingsChanged();
        WatchUi.requestUpdate();
    }
}
