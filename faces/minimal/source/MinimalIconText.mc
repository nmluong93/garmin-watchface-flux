// Purpose: Stateless renderer for a centred icon + text item of the Minimal face (the
// weather, data field 3 and data field 4), and the text fitting helper.
// CLAUDE.md ref: Section 2.1 — receives its text and icon, draws, returns. No state.

import Toybox.Graphics;
import Toybox.Lang;

class MinimalIconText {

    // Icon and text centred as one group on (x, y); the text is cut short so the group
    // fits maxWidth. Inputs: dc, centre, icon id (DrawUtils.ICON_*), text, max width in
    // pixels, text colour. Output: none.
    static function draw(
        dc as Dc, x as Number, y as Number, iconId as Number, text as String,
        maxWidth as Number, color as Number
    ) as Void {
        var font  = FontUtils.getSmall();
        var iconW = MinimalLayout.ICON_W * LayoutUtils.getIconScale(dc);
        var gap   = LayoutUtils.scale(dc, MinimalLayout.ICON_GAP);
        text = fitText(dc, text, font, maxWidth - iconW - gap);
        var left  = x - getWidth(dc, text) / 2;
        DrawUtils.drawIcon(dc, left + iconW / 2, y, iconId);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + iconW + gap, y, font, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Width of the icon + text group in pixels. Inputs: dc, text. Output: pixels.
    static function getWidth(dc as Dc, text as String) as Number {
        return MinimalLayout.ICON_W * LayoutUtils.getIconScale(dc)
            + LayoutUtils.scale(dc, MinimalLayout.ICON_GAP)
            + dc.getTextWidthInPixels(text, FontUtils.getSmall());
    }

    // The text, cut short until it fits the width in the given font (long city names).
    // Inputs: dc, text, font, width in pixels. Output: text that fits.
    static function fitText(
        dc as Dc, text as String, font as Graphics.FontType, maxWidth as Number
    ) as String {
        var fitted = text;
        while (fitted.length() > 1 && dc.getTextWidthInPixels(fitted, font) > maxWidth) {
            fitted = fitted.substring(0, fitted.length() - 1) as String;
        }
        return fitted;
    }
}
