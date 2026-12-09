// Purpose: Simulator UI tests that check the Minimal face fits the screen it runs on.
// CI runs them on one watch per screen size and shape (supported-devices.json), so a text
// that falls off the screen, under the sub-display, or into another text fails the PR.
// Stripped from non-test builds.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Test;

// Test-only helper: a screen-sized dc plus the boxes of every element, built from the same
// MinimalLayout constants and LayoutUtils calls the renderers draw with.
(:test)
class MinimalLayoutProbe {

    // Widest realistic texts per slot.
    static const SAMPLE_DATE  = "WED 30";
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

    // Box of a DrawUtils icon centred on (x, y): about 14 x 11 design pixels times its
    // zoom. Inputs: centre. Output: box.
    function iconBox(x as Number, y as Number) as Array<Number> {
        var k = LayoutUtils.getIconScale(dc);
        return [x - 7 * k, y - 5 * k, 14 * k, 11 * k];
    }

    // Every box of the face: [[name, box], ...] with the widest sample texts and every
    // option on (seconds, weather, field 4 at its widest). Fields 1, 2 and 3 are their
    // whole regions (live heart rate clips).
    function allBoxes() as Array {
        var boxes = [
            ["time", rowTextBox(MinimalLayout.ROW_TIME, 0, FontUtils.getTime(), SAMPLE_TIME)]
        ];
        var iconY = MinimalLayout.rowY(dc, MinimalLayout.ROW_SIDE_ICON, subscreen);
        for (var side = 0; side < 2; side++) {
            var clip = MinimalLayout.getSideValueClip(dc, subscreen, side);
            boxes.add(["field" + (side + 1) + " icon",
                iconBox(MinimalLayout.getSideX(dc, side), iconY)]);
            boxes.add(["field" + (side + 1), [clip[0], clip[1], clip[2], clip[3]]]);
        }
        var stat = MinimalLayout.getStatClip(dc, subscreen);
        boxes.add(["field3", [stat[0], stat[1], stat[2], stat[3]]]);
        var weather = MinimalLayout.getWeatherCenter(dc, subscreen);
        boxes.add(["weather", itemBox(weather[0], weather[1],
            MinimalLayout.getItemMaxWidth(dc, weather[1]))]);
        var f4 = MinimalLayout.getField4Center(dc, subscreen);
        boxes.add(["field4", itemBox(f4[0], f4[1],
            MinimalLayout.getField4MaxWidth(dc, subscreen))]);
        if (subscreen == null) {
            boxes.add(["date", dateBox(SAMPLE_DATE)]);
            var sec = MinimalLayout.getSecondsClip(dc, subscreen);
            boxes.add(["seconds", [sec[0], sec[1], sec[2], sec[3]]]);
        }
        return boxes;
    }

    // True when the disc (px, py, radius) shares a pixel with box b.
    static function discHitsBox(px as Float, py as Float, rad as Float, b as Array<Number>)
        as Boolean {
        var nx = px;
        if (px < b[0]) { nx = b[0].toFloat(); }
        if (px > b[0] + b[2]) { nx = (b[0] + b[2]).toFloat(); }
        var ny = py;
        if (py < b[1]) { ny = b[1].toFloat(); }
        if (py > b[1] + b[3]) { ny = (b[1] + b[3]).toFloat(); }
        return (px - nx) * (px - nx) + (py - ny) * (py - ny) < rad * rad;
    }

    // Name of the first box touching an edge gauge (its arc band, or any place of the heart
    // rate dot), or null. Same geometry as MinimalGauges. Input: boxes. Output: name.
    function firstBoxOnGauges(boxes as Array) as String? {
        var cx = width / 2;
        var cy = height / 2;
        var r = MinimalLayout.getArcRadius(dc);
        var band = MinimalLayout.getArcPen(dc) / 2.0 + 1;
        var dot = LayoutUtils.scale(dc, MinimalLayout.MARKER_R) + 1.0;
        var inset = MinimalLayout.MARKER_INSET_DEG;
        var ends = [MinimalLayout.LEFT_ARC_FROM, MinimalLayout.LEFT_ARC_TO,
            MinimalLayout.RIGHT_ARC_FROM, MinimalLayout.RIGHT_ARC_TO];
        for (var e = 0; e < 4; e += 2) {
            var from = ends[e];
            var to = ends[e + 1];
            for (var deg = from; deg <= to; deg++) {
                var a = Math.toRadians(deg);
                var px = cx + r * Math.sin(a);
                var py = cy - r * Math.cos(a);
                var isDot = deg >= from + inset && deg <= to - inset;
                for (var i = 0; i < boxes.size(); i++) {
                    var item = boxes[i] as Array;
                    var box = item[1] as Array<Number>;
                    if (discHitsBox(px.toFloat(), py.toFloat(), band.toFloat(), box)
                        || (isDot && discHitsBox(px.toFloat(), py.toFloat(), dot, box))) {
                        return (item[0] as String) + " at " + deg;
                    }
                }
            }
        }
        return null;
    }

    // Box of the date (no sub-display) with the given text. Input: text. Output: box.
    function dateBox(text as String) as Array<Number> {
        return textBox(width / 2, height / 2 + LayoutUtils.scale(dc, MinimalLayout.ROW_DATE),
            FontUtils.getSmall(), text);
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

// No two elements touch: weather, date, time, seconds, fields 1 to 3 with their icons
// and field 4, with the widest sample texts.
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

// No text, icon or live heart rate region touches an edge gauge or its heart rate dot (a
// clip there would erase the gauge every second).
(:test)
function minimalTextsClearOfGauges(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    logger.debug("gauge radius " + MinimalLayout.getArcRadius(p.dc) + " pen "
        + MinimalLayout.getArcPen(p.dc));
    var hit = p.firstBoxOnGauges(p.allBoxes());
    Test.assertMessage(hit == null, "on a gauge: " + hit);
    Test.assertMessage(MinimalLayout.getArcRadius(p.dc) + MinimalLayout.getArcPen(p.dc) / 2
        <= LayoutUtils.getScreenSize(p.dc) / 2, "gauge outside the screen");
    return true;
}

// Fields 1 and 2 fit their regions in the value font and field 3 with its icon (widest
// design values, uncut); every data field, fitted the way MinimalFace and MinimalIconText
// draw it, fits.
(:test)
function minimalValuesFitTheirRegions(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    var dc = p.dc;
    var iconW = MinimalLayout.ICON_W * LayoutUtils.getIconScale(dc);
    var sideRoom = 2 * LayoutUtils.scale(dc, MinimalLayout.SIDE_HALF_W);
    var statRoom = 2 * LayoutUtils.scale(dc, MinimalLayout.STAT_HALF_W) - iconW
        - LayoutUtils.scale(dc, MinimalLayout.ICON_GAP);
    var samples = [MinimalLayoutProbe.SAMPLE_HR, MinimalLayoutProbe.SAMPLE_STEPS,
        MinimalLayoutProbe.SAMPLE_BATT];
    for (var i = 0; i < samples.size(); i++) {
        var text = samples[i] as String;
        Test.assertMessage(dc.getTextWidthInPixels(text, FontUtils.getLabel()) <= sideRoom,
            text + " is cut in a side field");
        Test.assertMessage(dc.getTextWidthInPixels(text, FontUtils.getSmall()) <= statRoom,
            text + " is cut in field 3");
    }
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    for (var j = 0; j < ALL_FIELD_IDS.size(); j++) {
        var value = FieldFormatter.getCompactText(ALL_FIELD_IDS[j], snap, "C", 0);
        if (value == null) { continue; }
        var fitted = MinimalIconText.fitText(dc, value as String, FontUtils.getLabel(),
            sideRoom);
        Test.assertMessage(dc.getTextWidthInPixels(fitted, FontUtils.getLabel()) <= sideRoom
            || fitted.length() == 1, "field " + ALL_FIELD_IDS[j] + " too wide: " + fitted);
    }
    return true;
}

// The day, date and seconds sit inside the sub-display of Instinct-style watches.
(:test)
function minimalSubscreenDateAndSeconds(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    if (p.subscreen == null) { return true; }
    var sub = p.subscreen as [Number, Number, Number, Number];
    var sx = sub[0] + sub[2] / 2;
    var day  = p.textBox(sx, MinimalLayout.getSubDateLineY(p.dc, sub, 0), FontUtils.getSmall(),
        "WED");
    var date = p.textBox(sx, MinimalLayout.getSubDateLineY(p.dc, sub, 1), FontUtils.getSmall(),
        "30");
    var sec = MinimalLayout.getSecondsClip(p.dc, p.subscreen);
    var secBox = [sec[0], sec[1], sec[2], sec[3]];
    logger.debug("sub " + sub + " day " + day + " date " + date + " seconds " + secBox);
    var subBox = [sub[0], sub[1], sub[2], sub[3]];
    Test.assertMessage(MinimalLayoutProbe.isInside(day, subBox), "day leaves the sub-display");
    Test.assertMessage(MinimalLayoutProbe.isInside(secBox, subBox),
        "seconds leave the sub-display");
    Test.assertMessage(!MinimalLayoutProbe.boxesOverlap(day, date), "day overlaps the date");
    Test.assertMessage(!MinimalLayoutProbe.boxesOverlap(date, secBox),
        "seconds overlap the date");
    return true;
}

// Zones as UserProfile.getHeartRateZones gives them: zone 1 from 95, zone maxima after.
(:test)
function minimalHeartRateZone(logger as Test.Logger) as Boolean {
    var zones = [95, 114, 133, 152, 171, 190] as Array<Number>;
    Test.assertEqual(MinimalLayout.getHeartRateZone(62, zones), 0);
    Test.assertEqual(MinimalLayout.getHeartRateZone(95, zones), 1);
    Test.assertEqual(MinimalLayout.getHeartRateZone(114, zones), 1);
    Test.assertEqual(MinimalLayout.getHeartRateZone(115, zones), 2);
    Test.assertEqual(MinimalLayout.getHeartRateZone(152, zones), 3);
    Test.assertEqual(MinimalLayout.getHeartRateZone(153, zones), 4);
    Test.assertEqual(MinimalLayout.getHeartRateZone(172, zones), 5);
    Test.assertEqual(MinimalLayout.getHeartRateZone(250, zones), 5);
    Test.assertEqual(MinimalLayout.getHeartRateZone(-1, zones), 0);
    Test.assertEqual(MinimalLayout.getHeartRateZone(150, null), 0);
    Test.assertEqual(MinimalLayout.getHeartRateZone(150, [100, 120] as Array<Number>), 0);
    return true;
}

// The heart rate zone of a heart rate with the watch's own zones is 0..5, and the snapshot
// zones are either unknown or the 6 values of UserProfile.getHeartRateZones (CLAUDE.md
// 8.7.5: exercises the new UserProfile read on this watch).
(:test)
function minimalHeartRateZoneFromProfile(logger as Test.Logger) as Boolean {
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    var zones = snap.heartRateZones;
    logger.debug("zones " + zones + " heart rate " + snap.heartRate);
    Test.assertMessage(zones == null || (zones as Array<Number>).size() >= 6,
        "heart rate zones have fewer than 6 values");
    var zone = MinimalLayout.getHeartRateZone(snap.heartRate, zones);
    Test.assertMessage(zone >= 0 && zone <= 5, "zone out of range: " + zone);
    return true;
}

// Where the heart rate sits along the five zone segments: 20 points a zone, in proportion
// inside it, 0 below zone 1 or without zones, 100 at and above the zone 5 maximum.
(:test)
function minimalHeartRatePosition(logger as Test.Logger) as Boolean {
    var zones = [95, 114, 133, 152, 171, 190] as Array<Number>;
    Test.assertEqual(MinimalLayout.getHeartRatePosition(62, zones), 0);
    Test.assertEqual(MinimalLayout.getHeartRatePosition(95, zones), 0);
    Test.assertEqual(MinimalLayout.getHeartRatePosition(104, zones), 9);
    Test.assertEqual(MinimalLayout.getHeartRatePosition(114, zones), 20);
    Test.assertEqual(MinimalLayout.getHeartRatePosition(133, zones), 40);
    Test.assertEqual(MinimalLayout.getHeartRatePosition(153, zones), 61);
    Test.assertEqual(MinimalLayout.getHeartRatePosition(190, zones), 100);
    Test.assertEqual(MinimalLayout.getHeartRatePosition(250, zones), 100);
    Test.assertEqual(MinimalLayout.getHeartRatePosition(-1, zones), 0);
    Test.assertEqual(MinimalLayout.getHeartRatePosition(150, null), 0);
    var flat = [100, 100, 100, 100, 100, 100] as Array<Number>;
    Test.assertEqual(MinimalLayout.getHeartRatePosition(100, flat), 20);
    return true;
}

// Progress of the fields a gauge can fill: steps toward the goal, battery, Body Battery,
// stress, weekly active minutes, move bar; -1 without a goal or value.
(:test)
function minimalFieldProgress(logger as Test.Logger) as Boolean {
    var cache = new SensorCache();
    cache.refresh();
    var snapshot = cache.getSnapshot();
    snapshot.steps = 5000;
    snapshot.stepsGoal = 10000;
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_STEPS, snapshot), 50);
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_STEPS_GOAL, snapshot), 50);
    snapshot.steps = 15000;
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_STEPS, snapshot), 100);
    snapshot.stepsGoal = 0;
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_STEPS, snapshot), -1);
    snapshot.batteryPercent = 72;
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_BATTERY, snapshot), 72);
    snapshot.bodyBattery = -1;
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_BODY_BATTERY, snapshot), -1);
    snapshot.bodyBattery = 130;
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_BODY_BATTERY, snapshot), 100);
    snapshot.stress = 30;
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_STRESS, snapshot), 30);
    snapshot.activeMinutes = 75;
    snapshot.activeMinutesWeekGoal = 150;
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_ACTIVE_GOAL, snapshot), 50);
    snapshot.moveBarLevel = 3;
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_MOVE_BAR, snapshot), 60);
    snapshot.moveBarLevel = -1;
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_MOVE_BAR, snapshot), -1);
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_CALORIES, snapshot), -1);
    Test.assertEqual(MinimalLayout.getFieldProgress(FIELD_HEART_RATE, snapshot), -1);
    return true;
}

// Every renderer of the face draws with every option and every data field: date, time,
// seconds, both gauges for every field, the heart rate gauge in every zone, side values
// in every zone colour, field 3, weather and field 4.
(:test)
function minimalEveryFeatureDraws(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    var dc = p.dc;
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    var settings = new SettingsManager();
    var accent = settings.getAccentColor();
    var block = new MinimalTimeBlock();
    block.draw(dc, snap, settings, p.subscreen);
    block.drawSeconds(dc, snap, p.subscreen);
    var f4 = MinimalLayout.getField4Center(dc, p.subscreen);
    var f4w = MinimalLayout.getField4MaxWidth(dc, p.subscreen);
    var stat = MinimalLayout.getStatClip(dc, p.subscreen);
    for (var i = 0; i < ALL_FIELD_IDS.size(); i++) {
        var field = ALL_FIELD_IDS[i];
        MinimalGauges.drawGauge(dc, snap, 0, field, accent);
        MinimalGauges.drawGauge(dc, snap, 1, field, accent);
        var text = FieldFormatter.getFieldText(field, snap, "F", 60);
        if (text == null) { continue; }
        MinimalIconText.draw(dc, f4[0], f4[1], FieldFormatter.getFieldIcon(field, snap),
            text as String, f4w, MinimalLayout.COLOR_DIM);
        dc.setClip(stat[0], stat[1], stat[2], stat[3]);
        MinimalIconText.draw(dc, stat[0] + stat[2] / 2, stat[1] + stat[3] / 2,
            FieldFormatter.getFieldIcon(field, snap), text as String, stat[2],
            MinimalLayout.COLOR_DIM);
        dc.clearClip();
    }
    MinimalGauges.drawGauge(dc, snap, 0, FIELD_NONE, accent);
    snap.heartRateZones = [95, 114, 133, 152, 171, 190] as Array<Number>;
    var rates = [60, 100, 120, 140, 160, 185, 230, -1] as Array<Number>;
    for (var j = 0; j < rates.size(); j++) {
        snap.heartRate = rates[j];
        MinimalGauges.draw(dc, snap, FIELD_HEART_RATE, FIELD_HEART_RATE, accent);
        var zone = MinimalLayout.getHeartRateZone(rates[j], snap.heartRateZones);
        Test.assertMessage(MinimalLayout.getZoneColor(zone) != Graphics.COLOR_BLACK,
            "zone " + zone + " is black");
        for (var side = 0; side < 2; side++) {
            var clip = MinimalLayout.getSideValueClip(dc, p.subscreen, side);
            dc.setClip(clip[0], clip[1], clip[2], clip[3]);
            dc.setColor(MinimalLayout.getZoneColor(zone), Graphics.COLOR_TRANSPARENT);
            dc.drawText(clip[0] + clip[2] / 2, clip[1] + clip[3] / 2, FontUtils.getLabel(),
                FieldFormatter.formatCompact(rates[j]),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.clearClip();
        }
    }
    snap.heartRateZones = null;
    MinimalGauges.draw(dc, snap, FIELD_HEART_RATE, FIELD_STEPS, accent);
    var weather = MinimalLayout.getWeatherCenter(dc, p.subscreen);
    MinimalIconText.draw(dc, weather[0], weather[1],
        FieldFormatter.conditionIcon(snap.garminCondition),
        FieldFormatter.formatWeatherTemp(snap, "C"),
        MinimalLayout.getItemMaxWidth(dc, weather[1]), Graphics.COLOR_WHITE);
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

// Short day names for every Gregorian day_of_week, clamped out of range.
(:test)
function minimalDayNames(logger as Test.Logger) as Boolean {
    var block = new MinimalTimeBlock();
    Test.assertEqual(block.getDayName(1), "SUN");
    Test.assertEqual(block.getDayName(6), "FRI");
    Test.assertEqual(block.getDayName(7), "SAT");
    Test.assertEqual(block.getDayName(0), "SUN");
    Test.assertEqual(block.getDayName(9), "SAT");
    return true;
}
