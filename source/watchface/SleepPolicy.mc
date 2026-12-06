// Purpose: Decides what a face shows while the watch sleeps, the same way for every face.
// CLAUDE.md Section 4.1: the always-on look (white time only, no sensor read) only on
// screens that need burn-in protection (AMOLED). Those wake on every wrist turn because the
// screen itself turns on. MIP and LCD watches (Forerunner 55, Instinct, fenix, ...) do not
// reliably call onExitSleep on a wrist turn (it depends on the user's gesture setting and
// firmware), so they keep the full face while asleep, redrawn once a minute: an always-on
// MIP screen costs nothing to keep lit, and sensors are still read only once a minute.

import Toybox.Lang;
import Toybox.System;

module SleepPolicy {

    // True when this watch's screen needs burn-in protection (AMOLED). Output: Boolean.
    function hasBurnInScreen() as Boolean {
        var ds = System.getDeviceSettings();
        if (ds has :requiresBurnInProtection) {
            return ds.requiresBurnInProtection == true;
        }
        return false;
    }

    // True when the face must show the always-on look. Inputs: is the watch asleep, does the
    // screen need burn-in protection. Output: Boolean.
    function isAlwaysOnLook(isSleeping as Boolean, burnInScreen as Boolean) as Boolean {
        return isSleeping && burnInScreen;
    }

    // True when the per-second update (seconds, live heart rate) should run. Inputs: the
    // always-on look is shown, the face shows seconds or a live heart rate. Output: Boolean.
    function runsPartialUpdate(alwaysOnLook as Boolean, faceNeedsIt as Boolean) as Boolean {
        return !alwaysOnLook && faceNeedsIt;
    }
}
