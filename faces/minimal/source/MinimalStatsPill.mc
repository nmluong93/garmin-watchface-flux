// Purpose: Stateless renderer for the Minimal face's stats pill (HR | steps | battery)
// and the captions below it. Values come from the shared FieldFormatter.
// CLAUDE.md ref: Section 2.1 — receives the SensorSnapshot, draws, returns. No state.

import Toybox.Graphics;
import Toybox.Lang;

class MinimalStatsPill {

    // Captions under the cells, and the dots between them.
    public static const LABELS = ["HR", "STEPS", "BATT"] as Array<String>;
    public static const LABEL_DOT = "·";

    function initialize() {}

    // Pill outline, dividers, the three values and the captions.
    // Inputs: dc, snapshot, sub-display box or null. Output: none.
    function draw(
        dc as Dc, snapshot as SensorSnapshot, subscreen as [Number, Number, Number, Number]?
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

        var cellX = LayoutUtils.scale(dc, MinimalLayout.CELL_X);
        drawHeartRate(dc, snapshot, subscreen);
        _drawValue(dc, cx, y, FieldFormatter.formatCompact(snapshot.steps));
        _drawValue(dc, cx + cellX, y, FieldFormatter.formatPercent(snapshot.batteryPercent));

        var labelY = MinimalLayout.rowY(dc, MinimalLayout.ROW_LABEL, subscreen);
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var font   = FontUtils.getLabel();
        dc.setColor(MinimalLayout.COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - cellX, labelY, font, LABELS[0], center);
        dc.drawText(cx, labelY, font, LABELS[1], center);
        dc.drawText(cx + cellX, labelY, font, LABELS[2], center);
        dc.drawText(cx - divX, labelY, font, LABEL_DOT, center);
        dc.drawText(cx + divX, labelY, font, LABEL_DOT, center);
    }

    // The heart rate value in the left cell. Also the partial update (dc clipped to
    // MinimalLayout.getHeartRateClip), which clears the clip first.
    // Inputs: dc, snapshot, sub-display box or null. Output: none.
    function drawHeartRate(
        dc as Dc, snapshot as SensorSnapshot, subscreen as [Number, Number, Number, Number]?
    ) as Void {
        var text = FieldFormatter.getFieldText(FIELD_HEART_RATE, snapshot, "C", 0);
        _drawValue(dc, dc.getWidth() / 2 - LayoutUtils.scale(dc, MinimalLayout.CELL_X),
            MinimalLayout.rowY(dc, MinimalLayout.ROW_PILL, subscreen),
            (text != null) ? text as String : "--");
    }

    private function _drawValue(dc as Dc, x as Number, y as Number, text as String) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, FontUtils.getSmall(), text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
