// Purpose: Loads the Rajdhani fonts once and hands them to the components that draw text.
// CLAUDE.md ref: Section 4.1/4.3 — loaded in onLayout/onShow, released in onHide; the draw
// path only reads the loaded handles. FREE CONSTRAINT: Rajdhani is SIL OFL 1.1, free to bundle.
// The fonts are rendered per screen size by scripts/fonts/make-fonts.py (resources-fonts/).

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

module FontUtils {

    var _small as Graphics.FontType? = null;
    var _time  as Graphics.FontType? = null;

    // Load both fonts if they are not loaded yet. Falls back to the built-in fonts when a
    // font cannot be loaded. Input: none. Output: none.
    function load() as Void {
        if (_small != null && _time != null) { return; }
        try {
            _small = WatchUi.loadResource(Rez.Fonts.FluxSmall) as Graphics.FontType;
            _time  = WatchUi.loadResource(Rez.Fonts.FluxTime) as Graphics.FontType;
        } catch (ex instanceof Lang.Exception) {
            _small = null;
            _time  = null;
        }
    }

    // Drop the font handles so their memory can be freed (FluxView.onHide).
    function release() as Void {
        _small = null;
        _time  = null;
    }

    // Font for every small text: data fields, date, seconds. Output: Rajdhani or FONT_XTINY.
    function getSmall() as Graphics.FontType {
        return (_small != null) ? _small as Graphics.FontType : Graphics.FONT_XTINY;
    }

    // Font for the HH:MM time (digits and colon only). Output: Rajdhani or FONT_NUMBER_MEDIUM.
    function getTime() as Graphics.FontType {
        return (_time != null) ? _time as Graphics.FontType : Graphics.FONT_NUMBER_MEDIUM;
    }

    // True when the Rajdhani time font is loaded: its line box is tight around the digits,
    // unlike the built-in number fonts. Output: Boolean.
    function isCustomTime() as Boolean {
        return _time != null;
    }
}
