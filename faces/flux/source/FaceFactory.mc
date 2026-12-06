// Purpose: Creates this app's face design — the Flux face (Rajdhani, data fields, gauges).
// CLAUDE.md ref: Section 2.1 — every face folder has one FaceFactory; the shared FluxView
// calls it, so the shared code never names a face.

import Toybox.Lang;

class FaceFactory {

    // Input: the shared settings. Output: the face FluxView draws with.
    static function create(settings as SettingsManager) as FaceDesign {
        return new FluxFace(settings);
    }
}
