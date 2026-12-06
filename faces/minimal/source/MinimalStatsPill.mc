// Purpose: Stateless renderer for the Minimal face's stats pill — data fields 1 | 2 | 3
// (heart rate | steps | battery by default) with their captions below. Values and
// captions come from the shared FieldFormatter, so every Flux data field works here.
// CLAUDE.md ref: Section 2.1 — receives the SensorSnapshot, draws, returns. No state.

import Toybox.Graphics;
import Toybox.Lang;

class MinimalStatsPill {

    // Dot drawn between the captions.
    public static const LABEL_DOT = "·";

    function initialize() {}

    // Pill outline, dividers, the three field values and their captions.
    // Inputs: dc, snapshot, settings (field choices, unit, time zone), sub-display box or
    // null. Output: none.
    function draw(
        dc as Dc, snapshot as SensorSnapshot, settings as SettingsManager,
        subscreen as [Number, Number, Number, Number]?
    ) as Void {
        var cx    = dc.getWidth() / 2;
        var y     = MinimalLayout.rowY(dc, MinimalLayout.ROW_PILL, subscreen);
        var halfW = LayoutUtils.scale(dc, MinimalLayout.PILL_HALF_W);
        var halfH = LayoutUtils.scale(dc, MinimalLayout.PILL_HALF_H);
        var pen   = LayoutUtils.scale(dc, MinimalLayout.PILL_PEN);
        pen = (pen < 1) ? 1 : pen;

        dc.setColor(MinimalLayout.COLOR_OUTLINE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(pen);
        dc.drawRoundedRectangle(cx - halfW, y - halfH, 2 * halfW, 2 * halfH, halfH);
        var divX = LayoutUtils.scale(dc, MinimalLayout.DIVIDER_X);
        var divH = LayoutUtils.scale(dc, MinimalLayout.DIVIDER_HALF);
        dc.drawLine(cx - divX, y - divH, cx - divX, y + divH);
        dc.drawLine(cx + divX, y - divH, cx + divX, y + divH);

        var labelY = MinimalLayout.rowY(dc, MinimalLayout.ROW_LABEL, subscreen);
        var cellX  = LayoutUtils.scale(dc, MinimalLayout.CELL_X);
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        for (var cell = 0; cell < 3; cell++) {
            drawCell(dc, snapshot, settings, subscreen, cell);
            var caption = fitText(dc, FieldFormatter.getFieldLabel(getField(settings, cell)),
                FontUtils.getLabel(), MinimalLayout.getCaptionMaxWidth(dc, subscreen, cell));
            dc.setColor(MinimalLayout.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx + (cell - 1) * cellX, labelY, FontUtils.getLabel(), caption, center);
        }
        dc.setColor(MinimalLayout.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - divX, labelY, FontUtils.getLabel(), LABEL_DOT, center);
        dc.drawText(cx + divX, labelY, FontUtils.getLabel(), LABEL_DOT, center);
    }

    // The value of one cell, fitted to the cell. Also the live heart rate partial update
    // (dc clipped to MinimalLayout.getCellClip and cleared by the caller).
    // Inputs: dc, snapshot, settings, sub-display box or null, cell 0..2. Output: none.
    function drawCell(
        dc as Dc, snapshot as SensorSnapshot, settings as SettingsManager,
        subscreen as [Number, Number, Number, Number]?, cell as Number
    ) as Void {
        var text = FieldFormatter.getCompactText(getField(settings, cell), snapshot,
            settings.getWeatherUnit(), settings.getSecondTimeZoneMinutes());
        if (text == null) { return; }
        var clip = MinimalLayout.getCellClip(dc, subscreen, cell);
        var font = fitFont(dc, text as String, clip[2]);
        var fitted = fitText(dc, text as String, font, clip[2]);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2 + (cell - 1) * LayoutUtils.scale(dc, MinimalLayout.CELL_X),
            MinimalLayout.rowY(dc, MinimalLayout.ROW_PILL, subscreen), font, fitted,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // The data field shown in a cell. Inputs: settings, cell 0..2. Output: FIELD_* id.
    static function getField(settings as SettingsManager, cell as Number) as Number {
        if (cell == 0) { return settings.getDataField1(); }
        if (cell == 1) { return settings.getDataField2(); }
        return settings.getDataField3();
    }

    // The value font, or the smaller caption font when the value is too wide for the
    // cell. Inputs: dc, text, cell width. Output: font.
    static function fitFont(dc as Dc, text as String, maxWidth as Number)
        as Graphics.FontType {
        if (dc.getTextWidthInPixels(text, FontUtils.getSmall()) <= maxWidth) {
            return FontUtils.getSmall();
        }
        return FontUtils.getLabel();
    }

    // The text, cut short until it fits the cell in the given font (long city names).
    // Inputs: dc, text, font, cell width. Output: text that fits.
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
