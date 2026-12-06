// Purpose: Shared watch face orchestrator. Owns data, settings and lifecycle; drawing is
// delegated to the face design this app was built with (FaceDesign via FaceFactory).
// CLAUDE.md ref: Section 2.1 — FluxView coordinates; it does NOT render directly.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class FluxView extends WatchUi.WatchFace {

    // The face design of this app (faces/<face>/source)
    private var _face as FaceDesign?;

    // Data & Settings — shared by every face
    private var _sensorCache    as SensorCache?;
    private var _weatherFetcher as WeatherFetcher?;
    private var _settings       as SettingsManager?;

    function initialize() {
        WatchFace.initialize();
    }

    // Called once when the watch face is loaded. Allocate all resources here.
    // CLAUDE.md Section 4.1: allocate in onShow/onLayout, never in onUpdate.
    function onLayout(dc as Dc) as Void {
        _settings       = new SettingsManager();
        _sensorCache    = new SensorCache();
        _weatherFetcher = new WeatherFetcher(_settings as SettingsManager);
        _face           = FaceFactory.create(_settings as SettingsManager);
        (_face as FaceDesign).loadFonts();
        (_face as FaceDesign).onLayout(dc);
    }

    // Called when the watch face becomes visible.
    function onShow() as Void {
        if (_face != null) { (_face as FaceDesign).loadFonts(); }
        if (_sensorCache != null) { (_sensorCache as SensorCache).refresh(); }
    }

    // Called once per minute (or when data changes): fresh snapshot, then the face draws.
    function onUpdate(dc as Dc) as Void {
        (_sensorCache as SensorCache).refresh();
        (_face as FaceDesign).draw(dc, (_sensorCache as SensorCache).getSnapshot());
    }

    // Called every second in low-power mode.
    // CLAUDE.md Section 4.1: the face redraws only its clipped regions — no full repaint.
    function onPartialUpdate(dc as Dc) as Void {
        var cache = _sensorCache as SensorCache;
        var hrChanged = cache.refreshLive();
        (_face as FaceDesign).drawPartial(dc, cache.getSnapshot(), hrChanged);
    }

    // Called when the watch enters low-power / AOD mode.
    function onEnterSleep() as Void {
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        WatchUi.requestUpdate();
    }

    // Called when the watch face is hidden. Release resources.
    // CLAUDE.md Section 4.3: always release in onHide.
    function onHide() as Void {
        if (_face != null) { (_face as FaceDesign).release(); }
        FontUtils.release();
    }

    // Called by FluxApp when phone/watch settings change.
    function onSettingsChanged() as Void {
        (_settings as SettingsManager).reload();
        if (_face != null) { (_face as FaceDesign).onSettingsChanged(); }
        WatchUi.requestUpdate();
    }

    // Called by FluxApp when storage changes (weather data from phone sync).
    // CLAUDE.md Section 4.2: weather refresh triggered by sync, not a timer.
    function onStorageChanged() as Void {
        (_weatherFetcher as WeatherFetcher).loadFromStorage();
        WatchUi.requestUpdate();
    }
}
