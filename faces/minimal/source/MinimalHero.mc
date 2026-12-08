// Purpose: Stateless renderer for the Minimal face's hero data field (field 1, heart rate
// by default): icon + big value under the time, coloured by heart rate zone, with a
// five-segment zone bar under it when the field is the heart rate.
// CLAUDE.md ref: Section 2.1 — receives the SensorSnapshot, draws, returns. No state.

import Toybox.Graphics;
import Toybox.Lang;

class MinimalHero {

    // Field 1 and, for the heart rate, the zone bar. Also the live heart rate partial
    // update (dc clipped to MinimalLayout.getHeroClip and cleared by the caller).
    // Inputs: dc, snapshot, settings (field choice, unit, time zone), sub-display box or
    // null. Output: none.
    static function draw(
        dc as Dc, snapshot as SensorSnapshot, settings as SettingsManager,
        subscreen as [Number, Number, Number, Number]?
    ) as Void {
        var field = settings.getDataField1();
        var text = FieldFormatter.getCompactText(field, snapshot, settings.getWeatherUnit(),
            settings.getSecondTimeZoneMinutes());
        if (text == null) { return; }
        var isHr  = (field == FIELD_HEART_RATE);
        var zone  = isHr
            ? MinimalLayout.getHeartRateZone(snapshot.heartRate, snapshot.heartRateZones) : 0;
        var cx    = dc.getWidth() / 2;
        var y     = MinimalLayout.rowY(dc, MinimalLayout.ROW_HERO, subscreen);
        var iconW = MinimalLayout.ICON_W * LayoutUtils.getIconScale(dc);
        var gap   = LayoutUtils.scale(dc, MinimalLayout.HERO_GAP);
        var room  = 2 * LayoutUtils.scale(dc, MinimalLayout.HERO_HALF_W) - iconW - gap;
        var font  = fitFont(dc, text as String, room);
        var value = MinimalIconText.fitText(dc, text as String, font, room);
        var left  = cx - (iconW + gap + dc.getTextWidthInPixels(value, font)) / 2;
        DrawUtils.drawIcon(dc, left + iconW / 2, y, FieldFormatter.getFieldIcon(field, snapshot));
        dc.setColor(MinimalLayout.getZoneColor(zone), Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + iconW + gap, y, font, value,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        if (isHr) {
            drawZoneBar(dc, MinimalLayout.rowY(dc, MinimalLayout.ROW_ZONES, subscreen), zone);
        }
    }

    // Five zone segments centred on row y: the current zone (1..5) taller and in its
    // colour, the others dark grey. Inputs: dc, centre y, zone 0..5. Output: none.
    static function drawZoneBar(dc as Dc, y as Number, zone as Number) as Void {
        var w    = LayoutUtils.scale(dc, MinimalLayout.ZONE_W);
        var step = w + LayoutUtils.scale(dc, MinimalLayout.ZONE_GAP);
        var x    = dc.getWidth() / 2 - (5 * step - (step - w)) / 2;
        for (var i = 1; i <= 5; i++) {
            var active = (i == zone);
            var h = MinimalLayout.getZoneHeight(dc, active);
            dc.setColor(active ? MinimalLayout.getZoneColor(i) : MinimalLayout.COLOR_TRACK,
                Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y - h / 2, w, h);
            x += step;
        }
    }

    // The hero font, or the small font when the value is too wide for the hero font.
    // Inputs: dc, text, width in pixels. Output: font.
    static function fitFont(dc as Dc, text as String, maxWidth as Number)
        as Graphics.FontType {
        if (dc.getTextWidthInPixels(text, FontUtils.getLabel()) <= maxWidth) {
            return FontUtils.getLabel();
        }
        return FontUtils.getSmall();
    }
}
