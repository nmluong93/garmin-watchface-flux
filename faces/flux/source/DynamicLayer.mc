// Purpose: Orchestrates all live-data components. Redrawn only when data changes.
// CLAUDE.md ref: Section 2.1 — DynamicLayer composes stateless components; holds no data itself.

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

class DynamicLayer {

    private var _settings        as SettingsManager;
    private var _timeComponent   as TimeComponent;
    private var _dateComponent   as DateComponent;
    private var _metricsComponent as MetricsComponent;
    private var _weatherComponent as WeatherComponent;
    private var _ringComponent   as RingComponent;
    private var _subscreen       as [Number, Number, Number, Number]?;

    // Components allocated once here — not inside draw methods.
    // CLAUDE.md Section 4.1: no object allocation in draw path.
    // Inputs: settings, and the sub-display box [x, y, w, h] of Instinct-style watches
    // (null on other watches), which is screen layout, not live data.
    function initialize(
        settings as SettingsManager, subscreen as [Number, Number, Number, Number]?
    ) {
        _settings         = settings;
        _subscreen        = subscreen;
        _timeComponent    = new TimeComponent();
        _dateComponent    = new DateComponent();
        _metricsComponent = new MetricsComponent();
        _weatherComponent = new WeatherComponent();
        _ringComponent    = new RingComponent();
    }

    // Full dynamic draw — called from FluxView.onUpdate() once per minute.
    // Receives an immutable SensorSnapshot — components must not store it.
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        var isAod = System.getDeviceSettings().doNotDisturb;

        if (isAod) {
            _drawAodMode(dc, snapshot);
            return;
        }

        _timeComponent.draw(dc, snapshot);
        _dateComponent.draw(dc, snapshot);
        _ringComponent.draw(dc, snapshot);
        _metricsComponent.draw(dc, snapshot, _settings, _subscreen);

        if (_settings.isWeatherEnabled()) {
            _weatherComponent.draw(dc, snapshot, _settings.getWeatherUnit());
        }
    }

    // Live heart rate — called from FluxView.onPartialUpdate() with a clipped dc when the
    // heart rate changed, so the number keeps up between once-a-minute full updates.
    function drawHeartRate(dc as Dc, snapshot as SensorSnapshot) as Void {
        if (System.getDeviceSettings().doNotDisturb) { return; }  // AOD path shows time only
        _metricsComponent.drawHeartRate(dc, snapshot);
        // On screens where the clip reaches the gauge arc, repaint the arc inside it.
        _ringComponent.draw(dc, snapshot);
    }

    // Partial draw — called from FluxView.onPartialUpdate() every second.
    // CLAUDE.md Section 4.1: draw seconds region only, dc is already clipped.
    function drawSeconds(dc as Dc, snapshot as SensorSnapshot) as Void {
        _timeComponent.drawSeconds(dc, snapshot);
    }

    // -------------------------------------------------------------------------
    // Private
    // -------------------------------------------------------------------------

    // AOD (Always-On Display) path: black bg + white time only.
    // CLAUDE.md Section 4.1: minimal pixels for AMOLED power savings.
    private function _drawAodMode(dc as Dc, snapshot as SensorSnapshot) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        _timeComponent.drawAod(dc, snapshot);
    }
}
