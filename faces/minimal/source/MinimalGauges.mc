// Purpose: Stateless renderer for the Minimal face's two edge gauges in the lower corners:
// heart rate zones (five segments and a dot at the current heart rate) for a heart rate
// field, else the field's progress (track and accent fill).
// CLAUDE.md ref: Section 2.1 — receives the SensorSnapshot, draws, returns. No state.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class MinimalGauges {

    // Both gauges: side 0 (left, field 1) and side 1 (right, field 2).
    // Inputs: dc, snapshot, the two field ids, accent colour. Output: none.
    static function draw(
        dc as Dc, snapshot as SensorSnapshot, field1 as Number, field2 as Number,
        accent as Number
    ) as Void {
        drawGauge(dc, snapshot, 0, field1, accent);
        drawGauge(dc, snapshot, 1, field2, accent);
    }

    // One gauge. Heart rate: zone segments (zone 1 at the bottom) and, in zones 1..5, the
    // current heart rate dot. Any other field: track, and its progress
    // (MinimalLayout.getFieldProgress) in the accent colour from the end nearest the
    // middle of the screen. Inputs: dc, snapshot, side 0/1, field id, accent. Output: none.
    static function drawGauge(
        dc as Dc, snapshot as SensorSnapshot, side as Number, field as Number,
        accent as Number
    ) as Void {
        if (field == FIELD_NONE) { return; }
        var from = (side == 0) ? MinimalLayout.LEFT_ARC_FROM : MinimalLayout.RIGHT_ARC_FROM;
        var to   = (side == 0) ? MinimalLayout.LEFT_ARC_TO : MinimalLayout.RIGHT_ARC_TO;
        var r    = MinimalLayout.getArcRadius(dc);
        dc.setPenWidth(MinimalLayout.getArcPen(dc));
        if (field == FIELD_HEART_RATE) {
            var zones = snapshot.heartRateZones;
            var zone  = MinimalLayout.getHeartRateZone(snapshot.heartRate, zones);
            var seg   = (to - from) / 5;
            var gap   = MinimalLayout.ZONE_GAP_DEG;
            for (var i = 0; i < 5; i++) {
                // Zone 1 sits at the bottom of either arc.
                var z = (side == 0) ? i + 1 : 5 - i;
                dc.setColor((z == zone) ? MinimalLayout.getZoneColor(z) : MinimalLayout.COLOR_TRACK,
                    Graphics.COLOR_TRANSPARENT);
                _arc(dc, r, from + i * seg + gap, from + (i + 1) * seg - gap);
            }
            if (zone == 0) { return; }   // no dot below zone 1 or without a heart rate
            var pos = MinimalLayout.getHeartRatePosition(snapshot.heartRate, zones);
            var inset = MinimalLayout.MARKER_INSET_DEG;
            var along = inset + (to - from - 2 * inset) * pos / 100;
            var deg   = (side == 0) ? from + along : to - along;
            _marker(dc, r, deg, MinimalLayout.getZoneColor(zone));
            return;
        }
        dc.setColor(MinimalLayout.COLOR_TRACK, Graphics.COLOR_TRANSPARENT);
        _arc(dc, r, from, to);
        var p = MinimalLayout.getFieldProgress(field, snapshot);
        if (p > 0) {
            var sweep = (to - from) * p / 100;
            dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
            if (side == 0) {
                _arc(dc, r, to - sweep, to);
            } else {
                _arc(dc, r, from, from + sweep);
            }
        }
    }

    // Arc on the gauge circle from clock angle a to b (degrees, 0 = 12 o'clock,
    // clockwise, a < b), with the current colour and pen. drawArc counts degrees
    // counter-clockwise from 3 o'clock, so clock angle c is (450 - c) % 360 there.
    private static function _arc(dc as Dc, r as Number, a as Number, b as Number) as Void {
        if (b <= a) { return; }
        dc.drawArc(dc.getWidth() / 2, dc.getHeight() / 2, r, Graphics.ARC_CLOCKWISE,
            (450 - a) % 360, (450 - b) % 360);
    }

    // The current heart rate dot at clock angle deg: a white ring around the zone colour.
    private static function _marker(dc as Dc, r as Number, deg as Number, color as Number)
        as Void {
        var a = Math.toRadians(deg);
        var x = dc.getWidth() / 2 + (r * Math.sin(a)).toNumber();
        var y = dc.getHeight() / 2 - (r * Math.cos(a)).toNumber();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, LayoutUtils.scale(dc, MinimalLayout.MARKER_R));
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, LayoutUtils.scale(dc, MinimalLayout.MARKER_INNER));
    }
}
