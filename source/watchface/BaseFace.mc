// Purpose: Shared base of every face design: the draw lifecycle (static cache, always-on
// path, clipped partial updates) is written once here; a face only fills in the hooks.
// CLAUDE.md ref: Section 2.1/2.4/4.1 — a new face extends BaseFace and overrides the hooks
// below; nothing shared or in another face changes.

import Toybox.Graphics;
import Toybox.Lang;

class BaseFace extends FaceDesign {

    // Always-on burn-in shift per step (208 px design units).
    public static const AOD_SHIFT = 4;

    protected var _settings  as SettingsManager;
    protected var _subscreen as [Number, Number, Number, Number]?;
    protected var _width     as Number = 0;
    protected var _height    as Number = 0;

    private var _staticCache as Graphics.BufferedBitmap?;
    private var _staticDirty as Boolean = true;
    private var _secondsClip as [Number, Number, Number, Number]?;
    private var _liveClips   as Array = [];

    // Input: the shared settings (read only through its getters).
    function initialize(settings as SettingsManager) {
        FaceDesign.initialize();
        _settings = settings;
    }

    // -------------------------------------------------------------------------
    // FaceDesign lifecycle — the same for every face
    // -------------------------------------------------------------------------

    // Screen size and sub-display, the face's own layout, the partial-update clips and the
    // static cache. CLAUDE.md Section 4.1: everything allocated here, not in the draw path.
    function onLayout(dc as Dc) as Void {
        _width     = dc.getWidth();
        _height    = dc.getHeight();
        _subscreen = LayoutUtils.getSubscreen();
        layout(dc);
        _secondsClip = getSecondsClip(dc);
        _liveClips   = getHeartRateClips(dc);
        _renderStatic();
    }

    // Black screen; the always-on look (drawAod) in low-power AOD, else the cached static
    // art and then the face's live data (drawDynamic).
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        if (_staticDirty) { _renderStatic(); }   // only after release() or a settings change
        dc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_BLACK);
        dc.clear();
        if (snapshot.isAlwaysOn) {
            // CLAUDE.md Section 4.1: AOD path is black background + white time only,
            // moved a little every minute so no pixel stays lit (burn-in protection).
            drawAod(dc, snapshot, _getAodShift(dc, snapshot.minute % 3),
                _getAodShift(dc, (snapshot.minute / 3) % 3));
            return;
        }
        if (_staticCache != null) {
            dc.drawBitmap(0, 0, _staticCache as Graphics.BufferedBitmap);
        } else {
            drawStatic(dc);
        }
        drawDynamic(dc, snapshot);
    }

    // Each heart rate clip when the heart rate changed, and the seconds clip when seconds
    // are on. CLAUDE.md Section 4.1: clipped regions only; the hooks clear their own clip.
    function drawPartial(dc as Dc, snapshot as SensorSnapshot, hrChanged as Boolean) as Void {
        if (snapshot.isAlwaysOn) { return; }
        try {
            if (hrChanged) {
                for (var i = 0; i < _liveClips.size(); i++) {
                    if (!isHeartRateShown(i)) { continue; }
                    var clip = _liveClips[i] as [Number, Number, Number, Number];
                    dc.setClip(clip[0], clip[1], clip[2], clip[3]);
                    drawHeartRate(dc, snapshot, i);
                    dc.clearClip();
                }
            }
            if (_secondsClip != null && _settings.isSecondsEnabled()) {
                var sec = _secondsClip as [Number, Number, Number, Number];
                dc.setClip(sec[0], sec[1], sec[2], sec[3]);
                drawSeconds(dc, snapshot);
                dc.clearClip();
            }
        } catch (ex instanceof Lang.Exception) {
            dc.clearClip();   // Never let a draw throw (CLAUDE.md 6.2)
        }
    }

    // Seconds on, or a region showing the live heart rate.
    function needsPartialUpdate() as Boolean {
        if (_settings.isSecondsEnabled()) { return true; }
        for (var i = 0; i < _liveClips.size(); i++) {
            if (isHeartRateShown(i)) { return true; }
        }
        return false;
    }

    // Static art may use settings (accent colour): render it again on the next draw.
    function onSettingsChanged() as Void {
        _staticDirty = true;
    }

    // CLAUDE.md Section 4.3: drop the cached bitmap when hidden.
    function release() as Void {
        _staticCache = null;
        _staticDirty = true;
    }

    // -------------------------------------------------------------------------
    // Hooks — override in a face (all optional)
    // -------------------------------------------------------------------------

    // Allocate the face's own renderers/layout for this screen (once, from onLayout).
    function layout(dc as Dc) as Void {}

    // Whether to cache drawStatic in a bitmap (else it is drawn on every full update).
    function useStaticCache() as Boolean { return true; }

    // Colours of the static cache bitmap; fewer colours use less memory.
    function getStaticPalette() as Array<ColorType> {
        return [Graphics.COLOR_BLACK, Graphics.COLOR_WHITE] as Array<ColorType>;
    }

    // Art that never changes at runtime (ticks, rings). Input: dc (cache or screen).
    function drawStatic(dc as Dc) as Void {}

    // Live data over the static art, once a minute. Inputs: dc, snapshot.
    function drawDynamic(dc as Dc, snapshot as SensorSnapshot) as Void {}

    // Always-on look (AMOLED asleep) on a cleared black screen: the white time only, moved
    // by (dx, dy) pixels, which change every minute. Inputs: dc, snapshot, dx, dy.
    function drawAod(dc as Dc, snapshot as SensorSnapshot, dx as Number, dy as Number)
        as Void {}

    // Seconds region [x, y, w, h] redrawn every second, or null for no seconds.
    function getSecondsClip(dc as Dc) as [Number, Number, Number, Number]? { return null; }

    // Regions [[x, y, w, h], ...] that may show the live heart rate.
    function getHeartRateClips(dc as Dc) as Array { return []; }

    // Seconds, dc clipped to getSecondsClip: clear the clip, then draw. Inputs: dc, snapshot.
    function drawSeconds(dc as Dc, snapshot as SensorSnapshot) as Void {}

    // Whether region getHeartRateClips()[index] shows the heart rate with the current
    // settings. Input: clip index. Output: Boolean (default true).
    function isHeartRateShown(index as Number) as Boolean { return true; }

    // Live heart rate, dc clipped to getHeartRateClips()[index] (only when
    // isHeartRateShown(index)): clear and redraw it. Inputs: dc, snapshot, clip index.
    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot, index as Number) as Void {}

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    // Burn-in shift step -1, 0 or +1 (from the minute) as pixels. Inputs: dc, step 0..2.
    private function _getAodShift(dc as Dc, step as Number) as Number {
        return (step - 1) * LayoutUtils.scale(dc, AOD_SHIFT);
    }

    private function _renderStatic() as Void {
        _staticDirty = false;
        _staticCache = null;
        if (!useStaticCache()) { return; }
        try {
            var bitmap = DrawUtils.createBitmap({
                :width   => _width,
                :height  => _height,
                :palette => getStaticPalette()
            });
            var bdc = bitmap.getDc();
            bdc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_BLACK);
            bdc.clear();
            drawStatic(bdc);
            _staticCache = bitmap;
        } catch (ex instanceof Lang.Exception) {
            _staticCache = null;   // no room: drawStatic draws on every full update instead
        }
    }
}
