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
    static const SAMPLE_DATE  = "WEDNESDAY 30";   // seconds off
    static const SAMPLE_DATE_SHORT = "WED 30";     // seconds on, beside the date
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

    // Every box of the face: [[name, box], ...] with the widest sample texts and every
    // option on (seconds, weather, field 4 at its widest).
    function allBoxes() as Array {
        var hero = MinimalLayout.getHeroClip(dc, subscreen);
        var stat2 = MinimalLayout.getStatClip(dc, subscreen, 0);
        var stat3 = MinimalLayout.getStatClip(dc, subscreen, 1);
        var boxes = [
            ["time", rowTextBox(MinimalLayout.ROW_TIME, 0, FontUtils.getTime(), SAMPLE_TIME)],
            ["hero", [hero[0], hero[1], hero[2], hero[3]]],
            ["stat2", [stat2[0], stat2[1], stat2[2], stat2[3]]],
            ["stat3", [stat3[0], stat3[1], stat3[2], stat3[3]]]
        ];
        var weather = MinimalLayout.getWeatherCenter(dc, subscreen);
        boxes.add(["weather", itemBox(weather[0], weather[1],
            MinimalLayout.getItemMaxWidth(dc, weather[1]))]);
        var f4 = MinimalLayout.getField4Center(dc, subscreen);
        boxes.add(["field4", itemBox(f4[0], f4[1], MinimalLayout.getItemMaxWidth(dc, f4[1]))]);
        if (subscreen == null) {
            boxes.add(["date", dateBox(SAMPLE_DATE_SHORT)]);
            var sec = MinimalLayout.getSecondsClip(dc, subscreen);
            boxes.add(["seconds", [sec[0], sec[1], sec[2], sec[3]]]);
        }
        return boxes;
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

// No two elements touch: weather, date, time, seconds, hero, stats and field 4, with the
// widest sample texts.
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

// The full date (seconds off) is on screen and clear of the time and the weather.
(:test)
function minimalFullDateFits(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    if (p.subscreen != null) { return true; }
    var date = p.dateBox(MinimalLayoutProbe.SAMPLE_DATE);
    p.assertOnScreen(logger, "full date", date);
    var boxes = p.allBoxes();
    for (var i = 0; i < boxes.size(); i++) {
        var b = boxes[i] as Array;
        var name = b[0] as String;
        if (name.equals("time") || name.equals("weather")) {
            Test.assertMessage(!MinimalLayoutProbe.boxesOverlap(date, b[1] as Array<Number>),
                "full date overlaps " + name);
        }
    }
    return true;
}

// Field 1 fits the hero region in the hero font (widest design values) with its icon and
// the zone bar; fields 2 and 3 fit their regions uncut; every data field, fitted the way
// MinimalHero and MinimalIconText draw it, fits.
(:test)
function minimalValuesFitTheirRegions(logger as Test.Logger) as Boolean {
    var p = new MinimalLayoutProbe();
    var dc = p.dc;
    var iconW = MinimalLayout.ICON_W * LayoutUtils.getIconScale(dc);
    var heroRoom = 2 * LayoutUtils.scale(dc, MinimalLayout.HERO_HALF_W) - iconW
        - LayoutUtils.scale(dc, MinimalLayout.HERO_GAP);
    var statRoom = 2 * LayoutUtils.scale(dc, MinimalLayout.STAT_HALF_W) - iconW
        - LayoutUtils.scale(dc, MinimalLayout.ICON_GAP);
    var samples = [MinimalLayoutProbe.SAMPLE_HR, MinimalLayoutProbe.SAMPLE_STEPS,
        MinimalLayoutProbe.SAMPLE_BATT];
    for (var i = 0; i < samples.size(); i++) {
        var text = samples[i] as String;
        Test.assertMessage(dc.getTextWidthInPixels(text, FontUtils.getLabel()) <= heroRoom,
            text + " needs the small font in the hero");
        Test.assertMessage(dc.getTextWidthInPixels(text, FontUtils.getSmall()) <= statRoom,
            text + " is cut in a stat");
    }
    var step = LayoutUtils.scale(dc, MinimalLayout.ZONE_W)
        + LayoutUtils.scale(dc, MinimalLayout.ZONE_GAP);
    Test.assertMessage(5 * step <= 2 * LayoutUtils.scale(dc, MinimalLayout.HERO_HALF_W),
        "zone bar wider than the hero");
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    for (var j = 0; j < ALL_FIELD_IDS.size(); j++) {
        var value = FieldFormatter.getCompactText(ALL_FIELD_IDS[j], snap, "C", 0);
        if (value == null) { continue; }
        var font = MinimalHero.fitFont(dc, value as String, heroRoom);
        var fitted = MinimalIconText.fitText(dc, value as String, font, heroRoom);
        Test.assertMessage(dc.getTextWidthInPixels(fitted, font) <= heroRoom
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

// Every renderer of the face draws with every option and every data field: the tick
// ring (both bottom ticks), date, time, seconds, the hero in every zone, the stats,
// weather and field 4.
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
    var hero = MinimalLayout.getHeroClip(dc, p.subscreen);
    dc.setClip(hero[0], hero[1], hero[2], hero[3]);
    MinimalHero.draw(dc, snap, settings, p.subscreen);
    dc.clearClip();
    var zoneY = MinimalLayout.rowY(dc, MinimalLayout.ROW_ZONES, p.subscreen);
    for (var z = 0; z <= 5; z++) {
        MinimalHero.drawZoneBar(dc, zoneY, z);
        Test.assertMessage(MinimalLayout.getZoneColor(z) != Graphics.COLOR_BLACK,
            "zone " + z + " is black");
    }
    var f4 = MinimalLayout.getField4Center(dc, p.subscreen);
    var f4w = MinimalLayout.getItemMaxWidth(dc, f4[1]);
    for (var i = 0; i < ALL_FIELD_IDS.size(); i++) {
        var text = FieldFormatter.getFieldText(ALL_FIELD_IDS[i], snap, "F", 60);
        if (text == null) { continue; }
        MinimalIconText.draw(dc, f4[0], f4[1],
            FieldFormatter.getFieldIcon(ALL_FIELD_IDS[i], snap), text as String, f4w);
        var stat = MinimalLayout.getStatClip(dc, p.subscreen, i % 2);
        dc.setClip(stat[0], stat[1], stat[2], stat[3]);
        MinimalIconText.draw(dc, stat[0] + stat[2] / 2, stat[1] + stat[3] / 2,
            FieldFormatter.getFieldIcon(ALL_FIELD_IDS[i], snap), text as String, stat[2]);
        dc.clearClip();
    }
    var weather = MinimalLayout.getWeatherCenter(dc, p.subscreen);
    MinimalIconText.draw(dc, weather[0], weather[1],
        FieldFormatter.conditionIcon(snap.garminCondition),
        FieldFormatter.formatWeatherTemp(snap, "C"),
        MinimalLayout.getItemMaxWidth(dc, weather[1]));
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
