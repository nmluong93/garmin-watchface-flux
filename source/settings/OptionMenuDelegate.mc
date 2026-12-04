// Purpose: Saves the option picked from a list setting's menu on the watch.
// CLAUDE.md ref: Section 2.3 — writes go through SettingsManager only.

import Toybox.Lang;
import Toybox.WatchUi;

class OptionMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _settings   as SettingsManager;
    private var _settingId  as Number;
    private var _parentItem as WatchUi.MenuItem;

    // Inputs: SettingsManager, the SETTING_* id being edited, and the parent menu item
    // whose sub-label shows the current value.
    function initialize(
        settings as SettingsManager, settingId as Number, parentItem as WatchUi.MenuItem
    ) {
        Menu2InputDelegate.initialize();
        _settings   = settings;
        _settingId  = settingId;
        _parentItem = parentItem;
    }

    // Save the picked value, update the parent's sub-label, and go back.
    function onSelect(item as WatchUi.MenuItem) as Void {
        var value = item.getId() as Number;
        _settings.setSettingValue(_settingId, value);
        _parentItem.setSubLabel(SettingsMenu.getOptionLabel(_settingId, value));
        SettingsMenuDelegate.notifySettingsChanged();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
