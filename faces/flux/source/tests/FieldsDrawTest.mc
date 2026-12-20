// Purpose: Simulator test that draws every data field in every slot of the Flux face, and
// the live heart rate path, on the target device. Field data comes from the shared
// FieldFormatter (source/tests/DataFieldsTest.mc checks the values). Stripped from
// non-test builds.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;

// Draw every field in every slot (the side gauges included), every icon, and the live
// heart rate path in both gauges.
(:test)
function everyFieldDrawsInEverySlot(logger as Test.Logger) as Boolean {
    var target = TestCanvas.create();
    var dc = target.getDc();
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    var metrics = new MetricsComponent();
    var weather = new WeatherComponent();
    var settings = new SettingsManager();
    var ids = ALL_FIELD_IDS;
    var cx = dc.getWidth() / 2;
    var cy = dc.getHeight() / 2;
    for (var i = 0; i < ids.size(); i++) {
        var text = FieldFormatter.getFieldText(ids[i], snap, "C", 0) as String;
        var icon = FieldFormatter.getFieldIcon(ids[i], snap);
        var upper  = cy + LayoutUtils.scale(dc, MetricsComponent.ROW_UPPER1);
        var bottom = cy + LayoutUtils.scale(dc, MetricsComponent.ROW_BOTTOM);
        MetricsComponent.drawSideItem(dc, cx, upper, MetricsComponent.SIDE_LEFT,
            MetricsComponent.COL_UPPER1, icon, text);
        MetricsComponent.drawSideItem(dc, cx, upper, MetricsComponent.SIDE_RIGHT,
            MetricsComponent.COL_UPPER1, icon, text);
        MetricsComponent.drawSideItem(dc, cx, bottom, MetricsComponent.SIDE_CENTER, 0,
            icon, text);
    }
    for (var id = 0; id <= DrawUtils.ICON_CALENDAR; id++) {
        DrawUtils.drawIcon(dc, cx, cy, id);
    }
    metrics.draw(dc, snap, settings, null);
    metrics.draw(dc, snap, settings, [cx, 0, cx, cy]);   // Instinct sub-display path
    weather.draw(dc, snap, settings.getWeatherUnit());
    // Every field in both side gauge places (fields 5 and 6), with and without a gauge arc.
    var ring = new RingComponent();
    for (var i = 0; i < ids.size(); i++) {
        metrics.drawGaugeField(dc, snap, settings, MetricsComponent.SIDE_LEFT, ids[i]);
        metrics.drawGaugeField(dc, snap, settings, MetricsComponent.SIDE_RIGHT, ids[i]);
        ring.draw(dc, snap, ids[i], ids[i]);
    }
    metrics.drawGaugeField(dc, snap, settings, MetricsComponent.SIDE_LEFT, FIELD_NONE);
    ring.draw(dc, snap, FIELD_NONE, FIELD_NONE);
    cache.refreshLive();
    var sides = [MetricsComponent.SIDE_LEFT, MetricsComponent.SIDE_RIGHT];
    for (var s = 0; s < sides.size(); s++) {
        var clip = MetricsComponent.getHeartRateClip(dc, sides[s] as Number);
        dc.setClip(clip[0], clip[1], clip[2], clip[3]);
        metrics.drawHeartRate(dc, snap, sides[s] as Number);
        dc.clearClip();
    }
    return true;
}
