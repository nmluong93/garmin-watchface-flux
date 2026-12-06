// Purpose: Contract every watch face design implements; FluxView talks to faces only here.
// CLAUDE.md ref: Section 2.1 — a face owns its layout and drawing; data, settings and the
// draw lifecycle are shared (FluxView, SensorCache, SettingsManager). Each store app
// compiles exactly one face (faces/<face>/source), created by that face's FaceFactory.

import Toybox.Graphics;
import Toybox.Lang;

class FaceDesign {

    function initialize() {}

    // Load this face's fonts through FontUtils.load (onLayout and onShow).
    // Input: none. Output: none.
    function loadFonts() as Void {}

    // Allocate everything the draw path needs (caches, clip rectangles) for this screen.
    // Called once from FluxView.onLayout, after loadFonts. Input: dc of the screen.
    function onLayout(dc as Dc) as Void {}

    // Full redraw, once a minute (FluxView.onUpdate). Draws the whole screen, including the
    // low-power / always-on look when the snapshot asks for it.
    // Inputs: dc and the immutable snapshot. Output: none. Must not allocate.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {}

    // Low-power second update (FluxView.onPartialUpdate): redraw only small clipped
    // regions, never the whole screen. Inputs: dc, snapshot and whether the heart rate
    // changed since the last call. Output: none. Must not allocate.
    function drawPartial(dc as Dc, snapshot as SensorSnapshot, hrChanged as Boolean) as Void {}

    // Whether drawPartial has anything to draw (seconds or a live heart rate on screen).
    // False lets FluxView skip the per-second update entirely. Output: Boolean.
    function needsPartialUpdate() as Boolean { return false; }

    // Settings changed: drop anything drawn from the old settings (e.g. cached bitmaps).
    function onSettingsChanged() as Void {}

    // Watch face hidden: release caches (FluxView.onHide). Input: none. Output: none.
    function release() as Void {}
}
