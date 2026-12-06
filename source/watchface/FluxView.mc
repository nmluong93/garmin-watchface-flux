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

    // Battery: while the watch sleeps (nobody is looking) every face shows the always-on
    // look, the white time only, and no sensor is read. A wrist turn (onExitSleep) reads
    // all data and shows the full face.
    private var _isSleeping  as Boolean = false;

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
        if (_sensorCache != null) { (_sensorCache as SensorCache).invalidate(); }
    }

    // Asleep (once a minute): the clock only, no sensor read, always-on look. Awake (every
    // second for a few seconds after a wrist turn): full data (sensors read once a minute,
    // SensorCache.refresh) and the full face.
    function onUpdate(dc as Dc) as Void {
        var cache = _sensorCache as SensorCache;
        if (_isSleeping) {
            cache.refreshClock();
        } else {
            cache.refresh();
        }
        var snapshot = cache.getSnapshot();
        snapshot.isAlwaysOn = _isSleeping;
        (_face as FaceDesign).draw(dc, snapshot);
    }

    // Every second in low-power mode (MIP screens). The always-on look has no seconds and
    // no heart rate, so nothing runs while asleep. CLAUDE.md Section 4.1: otherwise only
    // clipped regions, and nothing when the face shows no seconds and no live heart rate.
    function onPartialUpdate(dc as Dc) as Void {
        var face = _face as FaceDesign;
        if (_isSleeping || !face.needsPartialUpdate()) { return; }
        var cache = _sensorCache as SensorCache;
        var hrChanged = cache.refreshLive();
        face.drawPartial(dc, cache.getSnapshot(), hrChanged);
    }

    // The watch goes to low power (nobody is looking): always-on look, no sensor reads.
    function onEnterSleep() as Void {
        _isSleeping = true;
        WatchUi.requestUpdate();
    }

    // Wrist turn: read all data now and show the full face.
    function onExitSleep() as Void {
        _isSleeping = false;
        if (_sensorCache != null) { (_sensorCache as SensorCache).invalidate(); }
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
        (_sensorCache as SensorCache).invalidate();
        if (_face != null) { (_face as FaceDesign).onSettingsChanged(); }
        WatchUi.requestUpdate();
    }

    // Called by FluxApp when storage changes (weather data from phone sync).
    // CLAUDE.md Section 4.2: weather refresh triggered by sync, not a timer.
    function onStorageChanged() as Void {
        (_weatherFetcher as WeatherFetcher).loadFromStorage();
        (_sensorCache as SensorCache).invalidate();
        WatchUi.requestUpdate();
    }
}
