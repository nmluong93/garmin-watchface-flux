// Purpose: Simulator tests of the battery behaviour every face inherits from BaseFace
// (CLAUDE.md Section 4): always-on draws the time only and shifts it, no per-second work
// in always-on or when nothing live is shown, static art rendered once, sensors read once
// a minute. Runs for every face on every simulator test watch. Stripped from non-test builds.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;

// Test-only face that counts which BaseFace hooks run.
(:test)
class BatteryProbeFace extends BaseFace {

    var staticDraws  as Number = 0;
    var dynamicDraws as Number = 0;
    var aodDraws     as Number = 0;
    var secondsDraws as Number = 0;
    var heartDraws   as Array<Number> = [0, 0];
    var heartShown   as Array<Boolean> = [true, false];
    var lastDx as Number = 0;
    var lastDy as Number = 0;

    function initialize(settings as SettingsManager) {
        BaseFace.initialize(settings);
    }

    function useStaticCache() as Boolean { return Graphics has :createBufferedBitmap; }
    function drawStatic(dc as Dc) as Void { staticDraws++; }
    function drawDynamic(dc as Dc, snapshot as SensorSnapshot) as Void { dynamicDraws++; }

    function drawAod(dc as Dc, snapshot as SensorSnapshot, dx as Number, dy as Number)
        as Void {
        aodDraws++;
        lastDx = dx;
        lastDy = dy;
    }

    function getSecondsClip(dc as Dc) as [Number, Number, Number, Number]? {
        return [0, 0, 10, 10];
    }

    function getHeartRateClips(dc as Dc) as Array { return [[0, 0, 10, 10], [10, 0, 10, 10]]; }
    function isHeartRateShown(index as Number) as Boolean { return heartShown[index]; }
    function drawSeconds(dc as Dc, snapshot as SensorSnapshot) as Void { secondsDraws++; }

    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot, index as Number) as Void {
        heartDraws[index] = heartDraws[index] + 1;
    }
}

// Shared set-up: a laid-out probe face on a screen-sized canvas, and a snapshot.
(:test)
class BatteryRig {
    var canvas as Graphics.BufferedBitmap;
    var dc as Dc;
    var settings as SettingsManager;
    var face as BatteryProbeFace;
    var cache as SensorCache;

    function initialize() {
        canvas   = TestCanvas.create();
        dc       = canvas.getDc();
        settings = new SettingsManager();
        face     = new BatteryProbeFace(settings);
        face.onLayout(dc);
        cache    = new SensorCache();
        cache.refresh();
    }
}

// Always-on (watch asleep): only the time hook runs — no static art, no data fields.
(:test)
function batteryAlwaysOnDrawsOnlyTheTime(logger as Test.Logger) as Boolean {
    var rig = new BatteryRig();
    var snap = rig.cache.getSnapshot();
    snap.isAlwaysOn = true;
    rig.face.draw(rig.dc, snap);
    snap.isAlwaysOn = false;
    Test.assertEqual(rig.face.aodDraws, 1);
    Test.assertEqual(rig.face.dynamicDraws, 0);
    Test.assertMessage(rig.face.staticDraws <= 1, "static art drawn in always-on");
    return true;
}

// Always-on moves the time every minute (burn-in), by at most BaseFace.AOD_SHIFT.
(:test)
function batteryAlwaysOnShiftsAgainstBurnIn(logger as Test.Logger) as Boolean {
    var rig = new BatteryRig();
    var snap = rig.cache.getSnapshot();
    var max = LayoutUtils.scale(rig.dc, BaseFace.AOD_SHIFT);
    var seen = 0;
    var firstX = 0;
    var firstY = 0;
    var moved = false;
    snap.isAlwaysOn = true;
    var minute = snap.minute;
    for (var m = 0; m < 9; m++) {
        snap.minute = m;
        rig.face.draw(rig.dc, snap);
        var dx = rig.face.lastDx;
        var dy = rig.face.lastDy;
        Test.assertMessage(dx >= -max && dx <= max && dy >= -max && dy <= max,
            "shift too large: " + dx + "," + dy);
        if (seen == 0) { firstX = dx; firstY = dy; }
        if (dx != firstX || dy != firstY) { moved = true; }
        seen++;
    }
    snap.minute = minute;
    snap.isAlwaysOn = false;
    Test.assertMessage(moved || max == 0, "the always-on time never moves");
    return true;
}

// No per-second drawing in always-on, even when the heart rate changed.
(:test)
function batteryNoPartialUpdateInAlwaysOn(logger as Test.Logger) as Boolean {
    var rig = new BatteryRig();
    var snap = rig.cache.getSnapshot();
    snap.isAlwaysOn = true;
    rig.face.drawPartial(rig.dc, snap, true);
    snap.isAlwaysOn = false;
    Test.assertEqual(rig.face.secondsDraws, 0);
    Test.assertEqual(rig.face.heartDraws[0], 0);
    return true;
}

// The live heart rate redraws only regions that show it, and only when it changed;
// seconds only when the setting is on.
(:test)
function batteryLiveHeartRateOnlyWhereShown(logger as Test.Logger) as Boolean {
    var rig = new BatteryRig();
    var snap = rig.cache.getSnapshot();
    rig.face.drawPartial(rig.dc, snap, false);
    Test.assertEqual(rig.face.heartDraws[0], 0);
    rig.face.drawPartial(rig.dc, snap, true);
    Test.assertEqual(rig.face.heartDraws[0], 1);
    Test.assertEqual(rig.face.heartDraws[1], 0);
    Test.assertEqual(rig.face.secondsDraws, rig.settings.isSecondsEnabled() ? 2 : 0);
    return true;
}

// Nothing live on screen (seconds off, no heart rate region shown): FluxView skips the
// per-second update entirely, without reading a sensor.
(:test)
function batteryNoPerSecondWorkWhenNothingIsLive(logger as Test.Logger) as Boolean {
    var rig = new BatteryRig();
    Test.assertMessage(rig.face.needsPartialUpdate(), "a shown heart rate needs updates");
    rig.face.heartShown[0] = false;
    Test.assertEqual(rig.face.needsPartialUpdate(), rig.settings.isSecondsEnabled());
    return true;
}

// Static art is rendered once into the cache, again only after a settings change or
// onHide; full updates in between only blit it.
(:test)
function batteryStaticArtRenderedOnce(logger as Test.Logger) as Boolean {
    var rig = new BatteryRig();
    if (!rig.face.useStaticCache()) { return true; }   // API 3.x: drawn directly
    var snap = rig.cache.getSnapshot();
    var afterLayout = rig.face.staticDraws;
    rig.face.draw(rig.dc, snap);
    rig.face.draw(rig.dc, snap);
    rig.face.draw(rig.dc, snap);
    Test.assertEqual(rig.face.staticDraws, afterLayout);
    rig.face.onSettingsChanged();
    rig.face.draw(rig.dc, snap);
    rig.face.draw(rig.dc, snap);
    Test.assertEqual(rig.face.staticDraws, afterLayout + 1);
    rig.face.release();
    rig.face.draw(rig.dc, snap);
    Test.assertEqual(rig.face.staticDraws, afterLayout + 2);
    return true;
}

// Sensors are read once a minute: refresh() within the same minute keeps the snapshot
// (only seconds and heart rate change); invalidate() forces a full read.
(:test)
function batterySensorsReadOnceAMinute(logger as Test.Logger) as Boolean {
    var cache = new SensorCache();
    cache.refresh();
    var first = cache.getSnapshot();
    cache.refresh();
    cache.refresh();
    if (System.getClockTime().min == first.minute) {
        Test.assertMessage(cache.getSnapshot() == first, "sensors re-read within a minute");
    }
    cache.invalidate();
    cache.refresh();
    Test.assertMessage(cache.getSnapshot() != first, "invalidate did not force a read");
    return true;
}

// Asleep, only the clock is read: the snapshot is updated in place (no allocation, no
// sensor read) and keeps its data; a wrist turn (invalidate) reads everything again.
(:test)
function batteryAsleepReadsOnlyTheClock(logger as Test.Logger) as Boolean {
    var cache = new SensorCache();
    cache.refresh();
    var snap = cache.getSnapshot();
    var steps = snap.steps;
    snap.minute = -1;
    cache.refreshClock();
    Test.assertMessage(cache.getSnapshot() == snap, "clock refresh rebuilt the snapshot");
    Test.assertEqual(snap.minute, System.getClockTime().min);
    Test.assertEqual(snap.steps, steps);
    cache.invalidate();
    cache.refresh();
    Test.assertMessage(cache.getSnapshot() != snap, "wrist turn did not read the sensors");
    return true;
}

// One sleep cycle on this watch, as FluxView runs it: awake full face; asleep the
// always-on look only on a burn-in (AMOLED) screen, else still the full face with all data
// (MIP/LCD wrist turns do not reliably call onExitSleep); a wrist turn the full face again.
(:test)
function batterySleepCycleOnThisWatch(logger as Test.Logger) as Boolean {
    var rig = new BatteryRig();
    var burnIn = SleepPolicy.hasBurnInScreen();
    var snap = rig.cache.getSnapshot();
    var asleepStates = [false, true, false];
    for (var i = 0; i < asleepStates.size(); i++) {
        var asleep = asleepStates[i] as Boolean;
        var aodBefore = rig.face.aodDraws;
        var fullBefore = rig.face.dynamicDraws;
        snap.isAlwaysOn = SleepPolicy.isAlwaysOnLook(asleep, burnIn);
        rig.face.draw(rig.dc, snap);
        var showedAod = rig.face.aodDraws == aodBefore + 1;
        var showedFull = rig.face.dynamicDraws == fullBefore + 1;
        Test.assertMessage(showedAod != showedFull, "drew both or neither look");
        Test.assertMessage(showedAod == (asleep && burnIn),
            "asleep=" + asleep + " burnIn=" + burnIn + " always-on=" + showedAod);
    }
    snap.isAlwaysOn = false;
    return true;
}

// Asleep on a MIP/LCD watch the per-second update still follows the face's needs (seconds
// or live heart rate); on an AMOLED watch asleep nothing runs per second.
(:test)
function batterySleepPartialUpdateOnThisWatch(logger as Test.Logger) as Boolean {
    var burnIn = SleepPolicy.hasBurnInScreen();
    var aod = SleepPolicy.isAlwaysOnLook(true, burnIn);
    Test.assertEqual(SleepPolicy.runsPartialUpdate(aod, true), !burnIn);
    Test.assertEqual(SleepPolicy.runsPartialUpdate(aod, false), false);
    Test.assertEqual(SleepPolicy.runsPartialUpdate(false, true), true);
    return true;
}

// The awake and the MIP/LCD-asleep snapshot carries real data (sensors read), never only
// the clock: the full face never shows stale placeholders after a wrist turn.
(:test)
function batteryFullFaceAfterWakeReadsSensors(logger as Test.Logger) as Boolean {
    var cache = new SensorCache();
    cache.refresh();
    var asleep = cache.getSnapshot();
    cache.invalidate();                     // onExitSleep
    cache.refresh();                        // next onUpdate
    Test.assertMessage(cache.getSnapshot() != asleep, "wake did not re-read the sensors");
    return true;
}
