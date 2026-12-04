// Purpose: Simulator tests that run the real sensor + render path on the target device.
// These call the same code as onLayout()/onUpdate(), so a call to an API the device
// does not have (e.g. a Connect IQ 4.x API on the API 3.4 Forerunner 55) fails here
// with "Symbol Not Found" instead of on the watch. Stripped from non-test builds.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;

(:test)
function sensorCacheBuildsSnapshot(logger as Test.Logger) as Boolean {
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    Test.assertMessage(snap != null, "snapshot is null");
    Test.assertMessage(snap.dayOfWeek >= 1 && snap.dayOfWeek <= 7,
        "dayOfWeek out of range: " + snap.dayOfWeek);
    Test.assertMessage(snap.month >= 1 && snap.month <= 12, "month out of range");
    return true;
}

// Renders the static and dynamic layers into an offscreen bitmap the size of the screen.
(:test)
function layersRenderWithoutError(logger as Test.Logger) as Boolean {
    var settings = System.getDeviceSettings();
    var width    = settings.screenWidth;
    var height   = settings.screenHeight;
    var target   = new Graphics.BufferedBitmap({
        :width   => width,
        :height  => height,
        :palette => [Graphics.COLOR_BLACK, Graphics.COLOR_WHITE,
                     Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLUE]
    });
    var dc = target.getDc();

    var appSettings = new SettingsManager();
    var cache       = new SensorCache();
    var staticLayer = new StaticLayer(width, height, appSettings);
    var dynamic     = new DynamicLayer(appSettings);

    staticLayer.render(dc);
    staticLayer.drawCached(dc);
    dynamic.draw(dc, cache.getSnapshot());
    dynamic.drawSeconds(dc, cache.getSnapshot());
    staticLayer.release();
    logger.debug("rendered " + width + "x" + height);
    return true;
}
