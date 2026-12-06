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

// Renders this app's face (FaceFactory) into an offscreen bitmap the size of the screen:
// layout, a full draw, a partial update and release, as FluxView calls them.
(:test)
function faceRendersWithoutError(logger as Test.Logger) as Boolean {
    var settings = System.getDeviceSettings();
    var target   = TestCanvas.create();
    var dc = target.getDc();

    var cache = new SensorCache();
    cache.refresh();
    var face = FaceFactory.create(new SettingsManager());
    face.loadFonts();
    face.onLayout(dc);
    face.draw(dc, cache.getSnapshot());
    face.drawPartial(dc, cache.getSnapshot(), true);
    logger.debug("per-second update needed: " + face.needsPartialUpdate());
    face.onSettingsChanged();
    face.draw(dc, cache.getSnapshot());
    // Always-on look (AMOLED asleep): white time only, then back to the full face.
    var snapshot = cache.getSnapshot();
    snapshot.isAlwaysOn = true;
    face.draw(dc, snapshot);
    face.drawPartial(dc, snapshot, true);
    snapshot.isAlwaysOn = false;
    // Within the same minute refresh() keeps the snapshot and updates only live values.
    cache.refresh();
    if (System.getClockTime().min == snapshot.minute) {
        Test.assertMessage(cache.getSnapshot() == snapshot, "snapshot rebuilt within a minute");
    }
    cache.invalidate();
    cache.refresh();
    face.draw(dc, cache.getSnapshot());
    face.release();
    logger.debug("rendered " + settings.screenWidth + "x" + settings.screenHeight);
    return true;
}
