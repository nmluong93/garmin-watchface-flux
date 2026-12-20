// Purpose: Simulator UI tests that check the layout fits the screen of the device it runs on.
// CI runs them on one watch per screen size and shape (supported-devices.json), so a text
// or gauge that falls off the screen, or a row that runs into the time, fails the PR.
// Stripped from non-test builds.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;

// Test-only helper: a screen-sized dc plus the layout boxes, built from the same
// constants and LayoutUtils calls the components draw with.
(:test)
class LayoutProbe {

    // Widest realistic texts per slot (data fields are at most about 6 characters).
    static const SAMPLE_FIELD  = "88.8k";
    static const SAMPLE_TEMP   = "-88°F";
    static const SAMPLE_DATE   = "WED 30";
    static const SAMPLE_CITY   = "Ho Chi Min";
    static const SAMPLE_TIME   = "23:59";
    static const SAMPLE_GAUGE  = "188";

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

    // Box [x, y, w, h] of an icon + text side item, laid out like
    // MetricsComponent.drawSideItem. Inputs: design row, side, column (design px), text.
    function sideItemBox(row as Number, side as Number, column as Number, text as String)
        as Array<Number> {
        var y     = height / 2 + LayoutUtils.scale(dc, row);
        var iconW = MetricsComponent.ICON_W * LayoutUtils.getIconScale(dc);
        var gap   = LayoutUtils.scale(dc, MetricsComponent.TEXT_GAP);
        var w     = iconW + gap + dc.getTextWidthInPixels(text, FontUtils.getSmall());
        var h     = dc.getFontHeight(FontUtils.getSmall());
        var x     = width / 2 + side * LayoutUtils.scale(dc, column) - w / 2;
        return [x, y - h / 2, w, h];
    }

    // Box of centred text at a design row. Inputs: design row, font, text.
    function centredTextBox(row as Number, font as Graphics.FontType, text as String)
        as Array<Number> {
        var w = dc.getTextWidthInPixels(text, font);
        var h = dc.getFontHeight(font);
        return [width / 2 - w / 2, height / 2 + LayoutUtils.scale(dc, row) - h / 2, w, h];
    }

    // True when two boxes [x, y, w, h] share any pixel. Inputs: the two boxes.
    static function boxesOverlap(a as Array<Number>, b as Array<Number>) as Boolean {
        return a[0] < b[0] + b[2] && b[0] < a[0] + a[2]
            && a[1] < b[1] + b[3] && b[1] < a[1] + a[3];
    }

    // Box around one side gauge (arc plus pen width). Input: -1 left, 1 right.
    function gaugeBox(side as Number) as Array<Number> {
        var r = LayoutUtils.scale(dc, RingComponent.GAUGE_RADIUS)
            + LayoutUtils.scale(dc, RingComponent.GAUGE_WIDTH);
        var x = width / 2 + side * LayoutUtils.scale(dc, MetricsComponent.COL_X);
        var y = height / 2 + LayoutUtils.scale(dc, MetricsComponent.ROW_LOWER);
        return [x - r, y - r, 2 * r, 2 * r];
    }

    // Assert a box is fully on screen and clear of the sub-display (Instinct); logs it so
    // the CI log shows the layout.
    function assertOnScreen(logger as Test.Logger, name as String, box as Array<Number>)
        as Void {
        logger.debug(name + " " + box[0] + "," + box[1] + " " + box[2] + "x" + box[3]);
        Test.assertMessage(
            LayoutUtils.isBoxOnScreen(box[0], box[1], box[2], box[3], width, height, isRound),
            name + " is off screen on " + width + "x" + height + ": " + box[0] + "," + box[1]
                + " " + box[2] + "x" + box[3]);
        if (subscreen != null) {
            var sub = subscreen as [Number, Number, Number, Number];
            var clear = box[0] + box[2] <= sub[0] || box[0] >= sub[0] + sub[2]
                || box[1] + box[3] <= sub[1] || box[1] >= sub[1] + sub[3];
            Test.assertMessage(clear, name + " is under the sub-display " + sub[0] + ","
                + sub[1] + " " + sub[2] + "x" + sub[3]);
        }
    }
}

// Scaling maps the 208 px design to the screen and keeps the icon zoom sensible.
(:test)
function layoutScalesToScreen(logger as Test.Logger) as Boolean {
    var probe = new LayoutProbe();
    var size  = LayoutUtils.getScreenSize(probe.dc);
    logger.debug("screen " + probe.width + "x" + probe.height + " round=" + probe.isRound
        + " iconZoom=" + LayoutUtils.getIconScale(probe.dc));
    Test.assertEqualMessage(LayoutUtils.scale(probe.dc, LayoutUtils.DESIGN_SIZE), size,
        "208 design px should map to the screen size");
    Test.assertEqualMessage(LayoutUtils.scale(probe.dc, 0), 0, "0 stays 0");
    Test.assertMessage(LayoutUtils.scale(probe.dc, -72) < 0, "negative offsets stay negative");
    var zoom = LayoutUtils.getIconScale(probe.dc);
    Test.assertMessage(zoom >= 1 && zoom <= 3, "icon zoom out of range: " + zoom);
    return true;
}

// Every text, icon and gauge of the default layout is fully visible on this screen.
(:test)
function everyElementIsOnScreen(logger as Test.Logger) as Boolean {
    var p = new LayoutProbe();
    var left   = MetricsComponent.SIDE_LEFT;
    var right  = MetricsComponent.SIDE_RIGHT;
    var center = MetricsComponent.SIDE_CENTER;
    var c1     = MetricsComponent.COL_UPPER1;
    var c2     = MetricsComponent.COL_UPPER2;
    p.assertOnScreen(logger, "battery", p.sideItemBox(MetricsComponent.ROW_TOP, center, 0, "100%"));
    p.assertOnScreen(logger, "field1",
        p.sideItemBox(MetricsComponent.ROW_UPPER1, left, c1, LayoutProbe.SAMPLE_FIELD));
    // On Instinct-style watches field 2 is in the sub-display and field 3 is left out.
    if (p.subscreen == null) {
        p.assertOnScreen(logger, "field2",
            p.sideItemBox(MetricsComponent.ROW_UPPER1, right, c1, LayoutProbe.SAMPLE_FIELD));
        p.assertOnScreen(logger, "field3",
            p.sideItemBox(MetricsComponent.ROW_UPPER2, right, c2, LayoutProbe.SAMPLE_FIELD));
    }
    p.assertOnScreen(logger, "temperature",
        p.sideItemBox(MetricsComponent.ROW_UPPER2, left, c2, LayoutProbe.SAMPLE_TEMP));
    p.assertOnScreen(logger, "time",
        p.centredTextBox(0, FontUtils.getTime(), LayoutProbe.SAMPLE_TIME));
    p.assertOnScreen(logger, "date",
        p.centredTextBox(MetricsComponent.ROW_DATE, FontUtils.getSmall(),
            LayoutProbe.SAMPLE_DATE));
    p.assertOnScreen(logger, "leftGauge", p.gaugeBox(-1));
    p.assertOnScreen(logger, "rightGauge", p.gaugeBox(1));
    // A field without a gauge shows as icon + text in the gauge's place.
    var cx = MetricsComponent.COL_GAUGE_TEXT;
    p.assertOnScreen(logger, "field5Text",
        p.sideItemBox(MetricsComponent.ROW_LOWER, left, cx, LayoutProbe.SAMPLE_FIELD));
    p.assertOnScreen(logger, "field6Text",
        p.sideItemBox(MetricsComponent.ROW_LOWER, right, cx, LayoutProbe.SAMPLE_FIELD));
    p.assertOnScreen(logger, "field4",
        p.sideItemBox(MetricsComponent.ROW_BOTTOM, center, 0, LayoutProbe.SAMPLE_CITY));
    p.assertOnScreen(logger, "seconds", TimeComponent.getSecondsClip(p.dc));
    return true;
}

// The rows above and below the time leave room for its digits, the side texts don't run
// into the centre gutter, and the live heart rate fits inside its partial-update clip.
(:test)
function rowsDoNotOverlap(logger as Test.Logger) as Boolean {
    var p    = new LayoutProbe();
    var dc   = p.dc;
    // Digits fill about 60% of a built-in number font's line height; the Rajdhani time
    // font's line box is tight around the digits.
    var timeHeight = dc.getFontHeight(FontUtils.getTime());
    var halfDigits = FontUtils.isCustomTime() ? timeHeight / 2 : timeHeight * 3 / 10;
    var halfRow    = dc.getFontHeight(FontUtils.getSmall()) / 2;
    var upper2 = -LayoutUtils.scale(dc, MetricsComponent.ROW_UPPER2);
    var date   = LayoutUtils.scale(dc, MetricsComponent.ROW_DATE);
    logger.debug("time half-height " + halfDigits + ", row above at " + upper2
        + ", date at " + date + ", row half-height " + halfRow);
    Test.assertMessage(upper2 >= halfDigits, "row above the time overlaps the digits");
    Test.assertMessage(date >= halfDigits, "date overlaps the digits");

    var rowGap = LayoutUtils.scale(dc, MetricsComponent.ROW_UPPER2 - MetricsComponent.ROW_UPPER1);
    Test.assertMessage(rowGap >= halfRow, "upper rows overlap: gap " + rowGap);

    // Either gauge can show the live heart rate (field 5 left, field 6 right).
    var gaugeIconX = LayoutUtils.scale(dc, MetricsComponent.GAUGE_ICON_X);
    var colX       = LayoutUtils.scale(dc, MetricsComponent.COL_X);
    var clip = MetricsComponent.getHeartRateClip(dc, MetricsComponent.SIDE_LEFT);
    Test.assertMessage(clip[2] >= dc.getTextWidthInPixels(LayoutProbe.SAMPLE_GAUGE,
        FontUtils.getSmall()), "heart rate clip narrower than 3 digits");
    Test.assertMessage(clip[0] + clip[2] <= p.width / 2 - colX + gaugeIconX,
        "left heart rate clip reaches the gauge icon");
    var right = MetricsComponent.getHeartRateClip(dc, MetricsComponent.SIDE_RIGHT);
    Test.assertMessage(right[0] >= p.width / 2 + colX - gaugeIconX,
        "right heart rate clip reaches the gauge icon");
    Test.assertEqualMessage(right[2], clip[2], "gauge clips differ in width");
    return true;
}

// The Rajdhani fonts built for this screen size load (resources-fonts/ via monkey.jungle).
(:test)
function rajdhaniFontsLoad(logger as Test.Logger) as Boolean {
    var p = new LayoutProbe();
    logger.debug("small font height " + p.dc.getFontHeight(FontUtils.getSmall())
        + ", time font height " + p.dc.getFontHeight(FontUtils.getTime()));
    Test.assertMessage(FontUtils.isCustomTime(), "Rajdhani fonts did not load");
    return true;
}

// No two texts of the default layout touch: the time against the rows above and below
// and the seconds, and every row against its neighbours, with the widest sample texts.
(:test)
function textsDoNotOverlap(logger as Test.Logger) as Boolean {
    var p = new LayoutProbe();
    var left   = MetricsComponent.SIDE_LEFT;
    var right  = MetricsComponent.SIDE_RIGHT;
    var center = MetricsComponent.SIDE_CENTER;
    var c1     = MetricsComponent.COL_UPPER1;
    var c2     = MetricsComponent.COL_UPPER2;
    var digitsH = p.dc.getFontHeight(FontUtils.getTime());
    var timeBox = p.centredTextBox(0, FontUtils.getTime(), LayoutProbe.SAMPLE_TIME);
    if (!FontUtils.isCustomTime()) {
        // Built-in number fonts: the digits fill the middle 60% of the line box.
        digitsH = digitsH * 6 / 10;
        timeBox = [timeBox[0], -digitsH / 2 + p.height / 2, timeBox[2], digitsH];
    }
    var boxes = [
        ["time", timeBox],
        ["battery", p.sideItemBox(MetricsComponent.ROW_TOP, center, 0, "100")],
        ["field1", p.sideItemBox(MetricsComponent.ROW_UPPER1, left, c1, LayoutProbe.SAMPLE_FIELD)],
        ["temperature",
            p.sideItemBox(MetricsComponent.ROW_UPPER2, left, c2, LayoutProbe.SAMPLE_TEMP)],
        ["date", p.centredTextBox(MetricsComponent.ROW_DATE, FontUtils.getSmall(),
            LayoutProbe.SAMPLE_DATE)],
        ["seconds", TimeComponent.getSecondsClip(p.dc)],
        ["heartRate", MetricsComponent.getHeartRateClip(p.dc, MetricsComponent.SIDE_LEFT)],
        ["heartRateRight",
            MetricsComponent.getHeartRateClip(p.dc, MetricsComponent.SIDE_RIGHT)],
        ["field4", p.sideItemBox(MetricsComponent.ROW_BOTTOM, center, 0, LayoutProbe.SAMPLE_CITY)]
    ];
    if (p.subscreen == null) {
        boxes.add(["field2",
            p.sideItemBox(MetricsComponent.ROW_UPPER1, right, c1, LayoutProbe.SAMPLE_FIELD)]);
        boxes.add(["field3",
            p.sideItemBox(MetricsComponent.ROW_UPPER2, right, c2, LayoutProbe.SAMPLE_FIELD)]);
    }
    for (var i = 0; i < boxes.size(); i++) {
        for (var j = i + 1; j < boxes.size(); j++) {
            var a = boxes[i] as Array;
            var b = boxes[j] as Array;
            Test.assertMessage(!LayoutProbe.boxesOverlap(a[1] as Array<Number>, b[1] as Array<Number>),
                (a[0] as String) + " overlaps " + (b[0] as String));
        }
    }
    return true;
}
