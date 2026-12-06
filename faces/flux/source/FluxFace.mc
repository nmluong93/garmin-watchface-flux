// Purpose: The Flux face: data fields around a Rajdhani time, side gauges and hour ticks.
// CLAUDE.md ref: Section 2.1 — owns this face's layers; StaticLayer is cached once,
// DynamicLayer composes stateless components that draw from the SensorSnapshot.

import Toybox.Graphics;
import Toybox.Lang;

class FluxFace extends FaceDesign {

    private var _settings     as SettingsManager;
    private var _staticLayer  as StaticLayer?;
    private var _dynamicLayer as DynamicLayer?;

    // Partial update regions (set in onLayout, so onPartialUpdate never allocates)
    private var _secondsClipRect   as [Number, Number, Number, Number]?;
    private var _heartRateClipRect as [Number, Number, Number, Number]?;

    // Input: the shared settings (read only through its getters).
    function initialize(settings as SettingsManager) {
        FaceDesign.initialize();
        _settings = settings;
    }

    // Rajdhani fonts for this screen size (faces/flux/resources-fonts).
    function loadFonts() as Void {
        FontUtils.load(Rez.Fonts.FluxTime, Rez.Fonts.FluxSmall, null);
    }

    // Allocate the layers and clip rectangles, and render the static layer once.
    function onLayout(dc as Dc) as Void {
        _staticLayer  = new StaticLayer(dc.getWidth(), dc.getHeight(), _settings);
        _dynamicLayer = new DynamicLayer(_settings, LayoutUtils.getSubscreen());
        _secondsClipRect   = TimeComponent.getSecondsClip(dc);
        _heartRateClipRect = MetricsComponent.getHeartRateClip(dc);
        (_staticLayer as StaticLayer).render(dc);
    }

    // Static layer from cache, then the dynamic elements over it.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        (_staticLayer as StaticLayer).drawCached(dc);
        (_dynamicLayer as DynamicLayer).draw(dc, snapshot);
    }

    // Seconds region every second, the heart rate number when it changed.
    // CLAUDE.md Section 4.1: clipped regions only, no full repaint.
    function drawPartial(dc as Dc, snapshot as SensorSnapshot, hrChanged as Boolean) as Void {
        if (hrChanged) {
            var hrClip = _heartRateClipRect as [Number, Number, Number, Number];
            dc.setClip(hrClip[0], hrClip[1], hrClip[2], hrClip[3]);
            (_dynamicLayer as DynamicLayer).drawHeartRate(dc, snapshot);
            dc.clearClip();
        }
        if (_settings.isSecondsEnabled()) {
            var clip = _secondsClipRect as [Number, Number, Number, Number];
            dc.setClip(clip[0], clip[1], clip[2], clip[3]);
            (_dynamicLayer as DynamicLayer).drawSeconds(dc, snapshot);
            dc.clearClip();
        }
    }

    // The accent colour lives in the cached static layer: re-render it on the next draw.
    function onSettingsChanged() as Void {
        if (_staticLayer != null) { (_staticLayer as StaticLayer).invalidate(); }
    }

    // CLAUDE.md Section 4.3: drop the cached bitmap when hidden.
    function release() as Void {
        if (_staticLayer != null) { (_staticLayer as StaticLayer).release(); }
    }
}
