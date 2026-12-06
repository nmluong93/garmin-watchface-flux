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

    // Box of an icon + text item (MinimalIconText) of the given width centred on (x, y).
    function itemBox(x as Number, y as Number, w as Number) as Array<Number> {
        var h = dc.getFontHeight(FontUtils.getSmall());
        return [x - w / 2, y - h / 2, w, h];
    }

    // Every box of the face: [[name, box], ...] with the widest sample texts and every
    // option on (seconds, weather, field 4 at its widest).
    function allBoxes() as Array {
        var small = FontUtils.getSmall();
        var label = FontUtils.getLabel();
        var capSide = MinimalLayout.getCaptionMaxWidth(dc, subscreen, 0);
        var capMid  = MinimalLayout.getCaptionMaxWidth(dc, subscreen, 1);
        var widest  = widestCaption(label);
        var boxes = [
            ["time", rowTextBox(MinimalLayout.ROW_TIME, 0, FontUtils.getTime(), SAMPLE_TIME)],
            ["pill", pillBox()],
            ["leftLabel", rowTextBox(MinimalLayout.ROW_LABEL, -MinimalLayout.CELL_X, label,
                MinimalStatsPill.fitText(dc, widest, label, capSide))],
            ["middleLabel", rowTextBox(MinimalLayout.ROW_LABEL, 0, label,
                MinimalStatsPill.fitText(dc, widest, label, capMid))],
            ["rightLabel", rowTextBox(MinimalLayout.ROW_LABEL, MinimalLayout.CELL_X, label,
                MinimalStatsPill.fitText(dc, widest, label, capSide))],
            ["dotLeft", rowTextBox(MinimalLayout.ROW_LABEL, -MinimalLayout.DIVIDER_X, label,
                MinimalStatsPill.LABEL_DOT)],
            ["dotRight", rowTextBox(MinimalLayout.ROW_LABEL, MinimalLayout.DIVIDER_X, label,
                MinimalStatsPill.LABEL_DOT)]
        ];
        var weather = MinimalLayout.getWeatherCenter(dc, subscreen);
        boxes.add(["weather", itemBox(weather[0], weather[1],
            MinimalLayout.getItemMaxWidth(dc, weather[1]))]);
        var f4y = MinimalLayout.rowY(dc, MinimalLayout.ROW_FIELD4, subscreen);
        boxes.add(["field4", itemBox(width / 2, f4y, MinimalLayout.getItemMaxWidth(dc, f4y))]);
        if (subscreen == null) {
            boxes.add(["date", rowTextBox(MinimalLayout.ROW_DATE, 0, small, SAMPLE_DATE)]);
            var sec = MinimalLayout.getSecondsClip(dc, subscreen);
            boxes.add(["seconds", [sec[0], sec[1], sec[2], sec[3]]]);
        }
        return boxes;
    }

    // The widest caption FieldFormatter.getFieldLabel returns in this font.
    function widestCaption(font as Graphics.FontType) as String {
        var widest = "";
        for (var i = 0; i < ALL_FIELD_IDS.size(); i++) {
            var caption = FieldFormatter.getFieldLabel(ALL_FIELD_IDS[i]);
            if (dc.getTextWidthInPixels(caption, font) > dc.getTextWidthInPixels(widest, font)) {
                widest = caption;
            }
        }
        return widest;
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

// No two elements touch: weather, date, time, seconds, pill, captions and field 4, with
// the widest sample texts.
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

// Each value fits inside its pill cell (between the outline and the dividers), each cell
// clip (live heart rate) stays inside its cell, and every data field, fitted the way
// MinimalStatsPill draws it, fits every cell.
(:test)
function minimalValuesFitTheirCells(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    var small = FontUtils.getSmall();
    var halfW = MinimalLayout.PILL_HALF_W;
    var div   = MinimalLayout.DIVIDER_X;
    var cells = [p.cellBox(-halfW, -div), p.cellBox(-div, div), p.cellBox(div, halfW)];
    var samples = [MinimalLayoutProbe.SAMPLE_HR, MinimalLayoutProbe.SAMPLE_STEPS,
        MinimalLayoutProbe.SAMPLE_BATT];
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    for (var c = 0; c < 3; c++) {
        var cell = cells[c] as Array<Number>;
        var value = p.rowTextBox(MinimalLayout.ROW_PILL, (c - 1) * MinimalLayout.CELL_X, small,
            samples[c] as String);
        logger.debug("cell " + c + " " + cell + " value " + value);
        Test.assertMessage(MinimalLayoutProbe.isInside(value, cell),
            (samples[c] as String) + " leaves cell " + c);
        var clip = MinimalLayout.getCellClip(p.dc, p.subscreen, c);
        Test.assertMessage(MinimalLayoutProbe.isInside([clip[0], clip[1], clip[2], clip[3]],
            cell), "clip leaves cell " + c + ": " + clip);
        Test.assertMessage(clip[2] >= value[2], "cell " + c + " clip narrower than its value");
        for (var i = 0; i < ALL_FIELD_IDS.size(); i++) {
            var text = FieldFormatter.getCompactText(ALL_FIELD_IDS[i], snap, "C", 0);
            if (text == null) { continue; }
            var font = MinimalStatsPill.fitFont(p.dc, text as String, clip[2]);
            var fitted = MinimalStatsPill.fitText(p.dc, text as String, font, clip[2]);
            Test.assertMessage(p.dc.getTextWidthInPixels(fitted, font) <= clip[2]
                || fitted.length() == 1, "field " + ALL_FIELD_IDS[i] + " too wide: " + fitted);
        }
    }
    return true;
}

// The design's captions are never cut, and the seconds sit inside the sub-display of
// Instinct-style watches, under the day and date.
(:test)
function minimalCaptionsAndSeconds(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    var label = FontUtils.getLabel();
    var names = ["HR", "STEPS", "BATT"];
    for (var c = 0; c < 3; c++) {
        var room = MinimalLayout.getCaptionMaxWidth(p.dc, p.subscreen, c);
        Test.assertMessage(p.dc.getTextWidthInPixels(names[c] as String, label) <= room,
            (names[c] as String) + " is cut (" + room + " px)");
    }
    if (p.subscreen != null) {
        var sub = p.subscreen as [Number, Number, Number, Number];
        var sec = MinimalLayout.getSecondsClip(p.dc, p.subscreen);
        var dateY = MinimalLayout.getSubDateLineY(p.dc, sub, 1);
        var dateBox = p.textBox(sub[0] + sub[2] / 2, dateY, FontUtils.getSmall(), "30");
        logger.debug("sub " + sub + " date " + dateBox + " seconds " + sec);
        Test.assertMessage(MinimalLayoutProbe.isInside([sec[0], sec[1], sec[2], sec[3]],
            [sub[0], sub[1], sub[2], sub[3]]), "seconds leave the sub-display");
        Test.assertMessage(!MinimalLayoutProbe.boxesOverlap([sec[0], sec[1], sec[2], sec[3]],
            dateBox), "seconds overlap the date");
    }
    return true;
}

// Every renderer of the face draws with every option and every data field: the tick
// ring (both bottom ticks), date, time, seconds, pill cells, captions, weather, field 4.
(:test)
function minimalEveryFeatureDraws(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    var dc = p.dc;
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    var settings = new SettingsManager();
    MinimalTickRing.draw(dc, p.width, p.height, p.subscreen, settings.getAccentColor(), false);
    MinimalTickRing.draw(dc, p.width, p.height, p.subscreen, settings.getAccentColor(), true);
    var block = new MinimalTimeBlock();
    block.draw(dc, snap, settings, p.subscreen);
    block.drawSeconds(dc, snap, p.subscreen);
    var pill = new MinimalStatsPill();
    pill.draw(dc, snap, settings, p.subscreen);
    var f4y = MinimalLayout.rowY(dc, MinimalLayout.ROW_FIELD4, p.subscreen);
    var f4w = MinimalLayout.getItemMaxWidth(dc, f4y);
    for (var i = 0; i < ALL_FIELD_IDS.size(); i++) {
        var text = FieldFormatter.getFieldText(ALL_FIELD_IDS[i], snap, "F", 60);
        if (text == null) { continue; }
        MinimalIconText.draw(dc, p.width / 2, f4y,
            FieldFormatter.getFieldIcon(ALL_FIELD_IDS[i], snap), text as String, f4w);
    }
    var weather = MinimalLayout.getWeatherCenter(dc, p.subscreen);
    MinimalIconText.draw(dc, weather[0], weather[1],
        FieldFormatter.conditionIcon(snap.garminCondition),
        FieldFormatter.formatWeatherTemp(snap, "C"),
        MinimalLayout.getItemMaxWidth(dc, weather[1]));
    for (var c = 0; c < 3; c++) {
        var clip = MinimalLayout.getCellClip(dc, p.subscreen, c);
        dc.setClip(clip[0], clip[1], clip[2], clip[3]);
        pill.drawCell(dc, snap, settings, p.subscreen, c);
        dc.clearClip();
    }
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
