// Purpose: The Minimal face: green date, big time, a stats pill (HR | steps | battery)
// with captions, inside a 60-tick ring with green accents.
// CLAUDE.md ref: Section 2.1 — the tick ring is static (cached as a bitmap where the
// graphics pool allows); the rest is drawn from the SensorSnapshot by stateless renderers.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

class MinimalFace extends FaceDesign {

    private var _settings  as SettingsManager;
    private var _timeBlock as MinimalTimeBlock;
    private var _statsPill as MinimalStatsPill;
    private var _subscreen as [Number, Number, Number, Number]?;
    private var _width  as Number = 0;
    private var _height as Number = 0;
    private var _ringCache as Graphics.BufferedBitmap?;
    private var _ringDirty as Boolean = true;
    private var _hrClip    as [Number, Number, Number, Number]?;

    // Input: the shared settings (read only through its getters).
    function initialize(settings as SettingsManager) {
        FaceDesign.initialize();
        _settings  = settings;
        _timeBlock = new MinimalTimeBlock();
        _statsPill = new MinimalStatsPill();
    }

    // Rajdhani fonts (same family as Flux) for this screen size (faces/minimal/resources-fonts).
    function loadFonts() as Void {
        FontUtils.load(Rez.Fonts.MinimalTime, Rez.Fonts.MinimalSmall, Rez.Fonts.MinimalLabel);
    }

    // Screen size, sub-display, the heart rate clip and the cached tick ring.
    function onLayout(dc as Dc) as Void {
        _width     = dc.getWidth();
        _height    = dc.getHeight();
        _subscreen = LayoutUtils.getSubscreen();
        _hrClip    = MinimalLayout.getHeartRateClip(dc, _subscreen);
        _renderRing();
    }

    // Tick ring, date, time and stats; the always-on look is the white time only.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (snapshot.doNotDisturb) {
            // CLAUDE.md Section 4.1: AOD path is black background + white time only.
            _timeBlock.drawTime(dc, snapshot, _subscreen);
            return;
        }
        if (_ringDirty) { _renderRing(); }   // only after release(), like StaticLayer
        if (_ringCache != null) {
            dc.drawBitmap(0, 0, _ringCache as Graphics.BufferedBitmap);
        } else {
            MinimalTickRing.draw(dc, _width, _height, _subscreen);
        }
        _timeBlock.draw(dc, snapshot, _subscreen);
        _statsPill.draw(dc, snapshot, _subscreen);
    }

    // Live heart rate only, inside its cell. CLAUDE.md Section 4.1: clipped, no repaint.
    function drawPartial(dc as Dc, snapshot as SensorSnapshot, hrChanged as Boolean) as Void {
        if (!hrChanged || snapshot.doNotDisturb) { return; }
        try {
            var clip = _hrClip as [Number, Number, Number, Number];
            dc.setClip(clip[0], clip[1], clip[2], clip[3]);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            _statsPill.drawHeartRate(dc, snapshot, _subscreen);
            dc.clearClip();
        } catch (ex instanceof Lang.Exception) {
            dc.clearClip();   // Never let a draw throw (CLAUDE.md 6.2)
        }
    }

    // CLAUDE.md Section 4.3: drop the cached ring when hidden; re-rendered on next draw.
    function release() as Void {
        _ringCache = null;
        _ringDirty = true;
    }

    // Cache the tick ring in the graphics pool (API 4+, no app heap). On API 3.x watches
    // the 60 lines are drawn directly once a minute instead, so the small app heap is not
    // spent on a multi-colour screen-sized bitmap.
    private function _renderRing() as Void {
        _ringCache = null;
        _ringDirty = false;
        if (!(Graphics has :createBufferedBitmap)) { return; }
        try {
            var bitmap = DrawUtils.createBitmap({
                :width   => _width,
                :height  => _height,
                :palette => [Graphics.COLOR_BLACK, Graphics.COLOR_WHITE,
                    MinimalLayout.COLOR_ACCENT, MinimalLayout.COLOR_ACCENT_DIM,
                    MinimalLayout.COLOR_TICK, MinimalLayout.COLOR_TICK_DIM]
            });
            var bdc = bitmap.getDc();
            bdc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_BLACK);
            bdc.clear();
            MinimalTickRing.draw(bdc, _width, _height, _subscreen);
            _ringCache = bitmap;
        } catch (ex instanceof Lang.Exception) {
            _ringCache = null;   // fall back to drawing the ring directly
        }
    }
}
