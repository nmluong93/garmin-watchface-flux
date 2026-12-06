// Purpose: Simulator UI tests that check the Minimal face fits the screen it runs on.
// CI runs them on one watch per screen size and shape (supported-devices.json), so a text
// that falls off the screen, under the sub-display, or into another text fails the PR.
// Stripped from non-test builds.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;

// Test-only helper: a screen-sized dc plus the boxes of every element, built from the same
// MinimalLayout constants and LayoutUtils calls the renderers draw with.
(:test)
class MinimalLayoutProbe {

    // Widest realistic texts per slot.
    static const SAMPLE_DATE  = "WEDNESDAY 30";
    static const SAMPLE_TIME  = "20:08";
    static const SAMPLE_HR    = "188";
    static const SAMPLE_STEPS = "8.8k";    // FieldFormatter.formatCompact: at most 4 chars
    static const SAMPLE_BATT  = "100%";

    var dc as Dc;
    var width as Number;
    var height as Number;
    var isRound as Boolean;
    var subscreen as [Number, Number, Number, Number]?;
    private var _bitmap as Graphics.BufferedBitmap;

    function initialize() {
        var settings = System.getDeviceSettings();
        width   = settings.screenWidth;
        height  = settings.screenHeight;
        isRound = settings.screenShape == System.SCREEN_SHAPE_ROUND;
        subscreen = LayoutUtils.getSubscreen();
        FaceFactory.create(new SettingsManager()).loadFonts();
        _bitmap = TestCanvas.create();
        dc      = _bitmap.getDc();
    }

    // Box [x, y, w, h] of text centred on (x, y). Inputs: centre, font, text.
    function textBox(x as Number, y as Number, font as Graphics.FontType, text as String)
        as Array<Number> {
        var w = dc.getTextWidthInPixels(text, font);
        var h = dc.getFontHeight(font);
        return [x - w / 2, y - h / 2, w, h];
    }

    // Box of a centred text on a design row (with the sub-display shift).
    function rowTextBox(row as Number, dx as Number, font as Graphics.FontType, text as String)
        as Array<Number> {
        return textBox(width / 2 + LayoutUtils.scale(dc, dx),
            MinimalLayout.rowY(dc, row, subscreen), font, text);
    }

    // Box of the pill outline (pen included).
    function pillBox() as Array<Number> {
        var halfW = LayoutUtils.scale(dc, MinimalLayout.PILL_HALF_W);
        var halfH = LayoutUtils.scale(dc, MinimalLayout.PILL_HALF_H);
        var y = MinimalLayout.rowY(dc, MinimalLayout.ROW_PILL, subscreen);
        return [width / 2 - halfW - 1, y - halfH - 1, 2 * halfW + 2, 2 * halfH + 2];
    }

    // The value cell between two x offsets (design units) inside the pill, without the
    // outline and divider pens. Inputs: left and right design x. Output: box.
    function cellBox(left as Number, right as Number) as Array<Number> {
        var pen = LayoutUtils.scale(dc, MinimalLayout.PILL_PEN);
        pen = (pen < 1) ? 1 : pen;
        var halfH = LayoutUtils.scale(dc, MinimalLayout.PILL_HALF_H) - pen;
        var y  = MinimalLayout.rowY(dc, MinimalLayout.ROW_PILL, subscreen);
        var x1 = width / 2 + LayoutUtils.scale(dc, left) + pen;
        var x2 = width / 2 + LayoutUtils.scale(dc, right) - pen;
        return [x1, y - halfH, x2 - x1, 2 * halfH];
    }

    // True when box a lies fully inside box b.
    static function isInside(a as Array<Number>, b as Array<Number>) as Boolean {
        return a[0] >= b[0] && a[1] >= b[1] && a[0] + a[2] <= b[0] + b[2]
            && a[1] + a[3] <= b[1] + b[3];
    }

    // True when two boxes [x, y, w, h] share any pixel.
    static function boxesOverlap(a as Array<Number>, b as Array<Number>) as Boolean {
        return a[0] < b[0] + b[2] && b[0] < a[0] + a[2]
            && a[1] < b[1] + b[3] && b[1] < a[1] + a[3];
    }

    // Assert a box is fully on screen and clear of the sub-display; logs it for CI.
    function assertOnScreen(logger as Test.Logger, name as String, box as Array<Number>)
        as Void {
        logger.debug(name + " " + box[0] + "," + box[1] + " " + box[2] + "x" + box[3]);
        Test.assertMessage(
            LayoutUtils.isBoxOnScreen(box[0], box[1], box[2], box[3], width, height, isRound),
            name + " is off screen on " + width + "x" + height);
        if (subscreen != null) {
            var sub = subscreen as [Number, Number, Number, Number];
            var clear = box[0] + box[2] <= sub[0] || box[0] >= sub[0] + sub[2]
                || box[1] + box[3] <= sub[1] || box[1] >= sub[1] + sub[3];
            Test.assertMessage(clear, name + " is under the sub-display");
        }
    }

    // Every box of the face: [[name, box], ...] with the widest sample texts.
    function allBoxes() as Array {
        var small = FontUtils.getSmall();
        var label = FontUtils.getLabel();
        var boxes = [
            ["time", rowTextBox(MinimalLayout.ROW_TIME, 0, FontUtils.getTime(), SAMPLE_TIME)],
            ["pill", pillBox()],
            ["hrLabel", rowTextBox(MinimalLayout.ROW_LABEL, -MinimalLayout.CELL_X, label,
                MinimalStatsPill.LABELS[0])],
            ["stepsLabel", rowTextBox(MinimalLayout.ROW_LABEL, 0, label,
                MinimalStatsPill.LABELS[1])],
            ["battLabel", rowTextBox(MinimalLayout.ROW_LABEL, MinimalLayout.CELL_X, label,
                MinimalStatsPill.LABELS[2])],
            ["dotLeft", rowTextBox(MinimalLayout.ROW_LABEL, -MinimalLayout.DIVIDER_X, label,
                MinimalStatsPill.LABEL_DOT)],
            ["dotRight", rowTextBox(MinimalLayout.ROW_LABEL, MinimalLayout.DIVIDER_X, label,
                MinimalStatsPill.LABEL_DOT)]
        ];
        if (subscreen == null) {
            boxes.add(["date", rowTextBox(MinimalLayout.ROW_DATE, 0, small, SAMPLE_DATE)]);
        }
        return boxes;
    }
}

// Every element of the Minimal face is fully visible on this screen.
(:test)
function minimalEveryElementIsOnScreen(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    logger.debug("screen " + p.width + "x" + p.height + " round=" + p.isRound
        + " subscreen=" + (p.subscreen != null));
    var boxes = p.allBoxes();
    for (var i = 0; i < boxes.size(); i++) {
        var b = boxes[i] as Array;
        p.assertOnScreen(logger, b[0] as String, b[1] as Array<Number>);
    }
    return true;
}

// No two elements touch: date, time, pill and captions, with the widest sample texts.
(:test)
function minimalTextsDoNotOverlap(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    var boxes = p.allBoxes();
    for (var i = 0; i < boxes.size(); i++) {
        for (var j = i + 1; j < boxes.size(); j++) {
            var a = boxes[i] as Array;
            var b = boxes[j] as Array;
            Test.assertMessage(
                !MinimalLayoutProbe.boxesOverlap(a[1] as Array<Number>, b[1] as Array<Number>),
                (a[0] as String) + " overlaps " + (b[0] as String));
        }
    }
    return true;
}

// Each value fits inside its pill cell (between the outline and the dividers), and the
// live heart rate clip stays inside the heart rate cell.
(:test)
function minimalValuesFitTheirCells(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    var small = FontUtils.getSmall();
    var halfW = MinimalLayout.PILL_HALF_W;
    var div   = MinimalLayout.DIVIDER_X;
    var hrCell    = p.cellBox(-halfW, -div);
    var stepsCell = p.cellBox(-div, div);
    var battCell  = p.cellBox(div, halfW);
    var hr    = p.rowTextBox(MinimalLayout.ROW_PILL, -MinimalLayout.CELL_X, small,
        MinimalLayoutProbe.SAMPLE_HR);
    var steps = p.rowTextBox(MinimalLayout.ROW_PILL, 0, small, MinimalLayoutProbe.SAMPLE_STEPS);
    var batt  = p.rowTextBox(MinimalLayout.ROW_PILL, MinimalLayout.CELL_X, small,
        MinimalLayoutProbe.SAMPLE_BATT);
    logger.debug("cells " + hrCell + " " + stepsCell + " " + battCell);
    logger.debug("values " + hr + " " + steps + " " + batt);
    Test.assertMessage(MinimalLayoutProbe.isInside(hr, hrCell), "heart rate leaves its cell");
    Test.assertMessage(MinimalLayoutProbe.isInside(steps, stepsCell), "steps leave their cell");
    Test.assertMessage(MinimalLayoutProbe.isInside(batt, battCell), "battery leaves its cell");
    var clip = MinimalLayout.getHeartRateClip(p.dc, p.subscreen);
    Test.assertMessage(MinimalLayoutProbe.isInside([clip[0], clip[1], clip[2], clip[3]], hrCell),
        "heart rate clip leaves its cell: " + clip);
    Test.assertMessage(clip[2] >= hr[2], "heart rate clip narrower than 3 digits");
    return true;
}

// The Rajdhani fonts built for this screen size load (faces/minimal/resources-fonts).
(:test)
function minimalFontsLoad(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    logger.debug("time font height " + p.dc.getFontHeight(FontUtils.getTime())
        + ", small " + p.dc.getFontHeight(FontUtils.getSmall())
        + ", label " + p.dc.getFontHeight(FontUtils.getLabel()));
    Test.assertMessage(FontUtils.isCustomTime(), "Minimal fonts did not load");
    return true;
}

// Full day names for every Gregorian day_of_week, clamped out of range.
(:test)
function minimalDayNames(logger as Test.Logger) as Boolean {
    var block = new MinimalTimeBlock();
    Test.assertEqual(block.getDayName(1), "SUNDAY");
    Test.assertEqual(block.getDayName(6), "FRIDAY");
    Test.assertEqual(block.getDayName(7), "SATURDAY");
    Test.assertEqual(block.getDayName(0), "SUNDAY");
    Test.assertEqual(block.getDayName(9), "SATURDAY");
    return true;
}
