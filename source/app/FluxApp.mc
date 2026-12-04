// Purpose: Application entry point. Manages lifecycle and delegates to FluxView.
// CLAUDE.md ref: Section 2.1 — FluxApp is lifecycle only, no rendering logic here.

import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class FluxApp extends Application.AppBase {

    private var _view as FluxView?;

    function initialize() {
        AppBase.initialize();
    }

    // Called when the application starts. Return the initial view.
    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        _view = new FluxView();
        return [_view];
    }

    // On-watch settings menu (hold UP > Watch Face > Flux > Settings). Needed because a
    // sideloaded watch face gets no settings page in the Connect IQ phone app.
    // Output: the menu view and its input delegate.
    function getSettingsView()
        as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] or Null {
        var settings = new SettingsManager();
        return [new SettingsMenu(settings), new SettingsMenuDelegate(settings)];
    }

    // Called when settings change from the phone/watch settings page.
    // Delegates to the view to reload settings — no logic here.
    function onSettingsChanged() as Void {
        if (_view != null) {
            (_view as FluxView).onSettingsChanged();
        }
    }

    // Called when storage changes (e.g. weather data pushed from phone).
    // Triggers a weather data refresh in the view.
    function onStorageChanged() as Void {
        if (_view != null) {
            (_view as FluxView).onStorageChanged();
        }
    }
}
