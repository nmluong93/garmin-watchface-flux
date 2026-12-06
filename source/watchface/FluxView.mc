// Purpose: Main watch face orchestrator. Owns all layers, components, and the data refresh cycle.
// CLAUDE.md ref: Section 2.1 — FluxView coordinates layers; it does NOT render directly.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class FluxView extends WatchUi.WatchFace {

    // Layers
    private var _staticLayer  as StaticLayer?;
    private var _dynamicLayer as DynamicLayer?;

    // Data & Settings
    private var _sensorCache    as SensorCache?;
    private var _weatherFetcher as WeatherFetcher?;
    private var _settings       as SettingsManager?;

    // Partial update region for seconds (set in onLayout)
    private var _secondsClipRect as [Number, Number, Number, Number]?;
    // Partial update region for the live heart rate number (set in onLayout)
    private var _heartRateClipRect as [Number, Number, Number, Number]?;

    function initialize() {
        WatchFace.initialize();
    }

    // Called once when the watch face is loaded. Allocate all resources here.
    // CLAUDE.md Section 4.1: allocate in onShow/onLayout, never in onUpdate.
    function onLayout(dc as Dc) as Void {
        FontUtils.load();
        _settings       = new SettingsManager();
        _sensorCache    = new SensorCache();
        _weatherFetcher = new WeatherFetcher(_settings as SettingsManager);
        _staticLayer    = new StaticLayer(dc.getWidth(), dc.getHeight(), _settings as SettingsManager);
        _dynamicLayer   = new DynamicLayer(_settings as SettingsManager,
            LayoutUtils.getSubscreen());

        // Pre-define the partial-update regions (scaled to this screen) so that
        // onPartialUpdate never allocates.
        _secondsClipRect   = TimeComponent.getSecondsClip(dc);
        _heartRateClipRect = MetricsComponent.getHeartRateClip(dc);

        // Render static layer once and cache it
        (_staticLayer as StaticLayer).render(dc);
    }

    // Called when the watch face becomes visible.
    function onShow() as Void {
        FontUtils.load();
        (_sensorCache as SensorCache).refresh();
    }

    // Called once per minute (or when data changes).
    // CLAUDE.md Section 4.1: composite static cache + dynamic only.
    function onUpdate(dc as Dc) as Void {
        // Refresh sensor data snapshot
        (_sensorCache as SensorCache).refresh();
        var snapshot = (_sensorCache as SensorCache).getSnapshot();

        // Draw static layer from cache
        (_staticLayer as StaticLayer).drawCached(dc);

        // Draw dynamic elements over the static cache
        (_dynamicLayer as DynamicLayer).draw(dc, snapshot);
    }

    // Called every second in low-power mode.
    // CLAUDE.md Section 4.1: redraw only the seconds region, and the heart rate number
    // when it changed — no full repaint.
    function onPartialUpdate(dc as Dc) as Void {
        var cache = _sensorCache as SensorCache;
        var hrChanged = cache.refreshLive();
        var snapshot = cache.getSnapshot();

        if (hrChanged) {
            var hrClip = _heartRateClipRect as [Number, Number, Number, Number];
            dc.setClip(hrClip[0], hrClip[1], hrClip[2], hrClip[3]);
            (_dynamicLayer as DynamicLayer).drawHeartRate(dc, snapshot);
            dc.clearClip();
        }

        if ((_settings as SettingsManager).isSecondsEnabled()) {
            var clip = _secondsClipRect as [Number, Number, Number, Number];
            dc.setClip(clip[0], clip[1], clip[2], clip[3]);
            (_dynamicLayer as DynamicLayer).drawSeconds(dc, snapshot);
            dc.clearClip();
        }
    }

    // Called when the watch enters low-power / AOD mode.
    // CLAUDE.md Section 4.1: minimal draw — black bg + white time only.
    function onEnterSleep() as Void {
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        WatchUi.requestUpdate();
    }

    // Called when the watch face is hidden. Release resources.
    // CLAUDE.md Section 4.3: always release in onHide.
    function onHide() as Void {
        (_staticLayer as StaticLayer).release();
        FontUtils.release();
    }

    // Called by FluxApp when phone/watch settings change.
    function onSettingsChanged() as Void {
        (_settings as SettingsManager).reload();
        (_staticLayer as StaticLayer).invalidate(); // force re-render on next onUpdate
        WatchUi.requestUpdate();
    }

    // Called by FluxApp when storage changes (weather data from phone sync).
    // CLAUDE.md Section 4.2: weather refresh triggered by sync, not a timer.
    function onStorageChanged() as Void {
        (_weatherFetcher as WeatherFetcher).loadFromStorage();
        WatchUi.requestUpdate();
    }
}
