// Purpose: Loads the bitmap fonts of the active face once and hands them to its renderers.
// CLAUDE.md ref: Section 4.1/4.3 — loaded in onLayout/onShow, released in onHide; the draw
// path only reads the loaded handles. Shared by every face: each face passes its own font
// resource ids (faces/<face>/resources-fonts/, built by scripts/fonts/make-fonts.py).
// FREE CONSTRAINT: the bundled fonts are SIL OFL 1.1 (assets/fonts/), free to bundle.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

module FontUtils {

    var _time  as Graphics.FontType? = null;
    var _small as Graphics.FontType? = null;
    var _label as Graphics.FontType? = null;
    var _aod   as Graphics.FontType? = null;

    // Load a face's fonts if they are not loaded yet. Falls back to the built-in fonts
    // when a font cannot be loaded. Inputs: resource ids of the time font, the small text
    // font and (optional, null when the face has none) the label font. Output: none.
    function load(
        timeId as ResourceId, smallId as ResourceId, labelId as ResourceId?
    ) as Void {
        if (_small != null && _time != null) { return; }
        try {
            _time  = WatchUi.loadResource(timeId) as Graphics.FontType;
            _small = WatchUi.loadResource(smallId) as Graphics.FontType;
            if (labelId != null) {
                _label = WatchUi.loadResource(labelId) as Graphics.FontType;
            }
        } catch (ex instanceof Lang.Exception) {
            _time  = null;
            _small = null;
            _label = null;
        }
    }

    // Load a smaller time font for the always-on look, for a face whose time font would
    // light too many pixels there (Garmin's 10% always-on limit). Falls back to getTime().
    // Input: resource id of the always-on time font. Output: none.
    function loadAod(aodId as ResourceId) as Void {
        if (_aod != null) { return; }
        try {
            _aod = WatchUi.loadResource(aodId) as Graphics.FontType;
        } catch (ex instanceof Lang.Exception) {
            _aod = null;
        }
    }

    // Drop the font handles so their memory can be freed (FluxView.onHide).
    function release() as Void {
        _time  = null;
        _small = null;
        _label = null;
        _aod   = null;
    }

    // Font for small texts: data fields, date, seconds. Output: custom or FONT_XTINY.
    function getSmall() as Graphics.FontType {
        return (_small != null) ? _small as Graphics.FontType : Graphics.FONT_XTINY;
    }

    // Font for the HH:MM time (digits and colon only). Output: custom or FONT_NUMBER_MEDIUM.
    function getTime() as Graphics.FontType {
        return (_time != null) ? _time as Graphics.FontType : Graphics.FONT_NUMBER_MEDIUM;
    }

    // Font for the always-on time: the always-on font when the face loaded one (loadAod),
    // else the time font. Output: Graphics.FontType.
    function getAod() as Graphics.FontType {
        return (_aod != null) ? _aod as Graphics.FontType : getTime();
    }

    // Font for tiny captions; the small font when the face has no label font.
    // Output: custom label font, else getSmall().
    function getLabel() as Graphics.FontType {
        return (_label != null) ? _label as Graphics.FontType : getSmall();
    }

    // True when the custom time font is loaded: its line box is tight around the digits,
    // unlike the built-in number fonts. Output: Boolean.
    function isCustomTime() as Boolean {
        return _time != null;
    }
}
