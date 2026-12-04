# ⚡ Garmin Watchface Flux

A data-rich, **battery-optimized** Garmin Connect IQ watch face inspired by Carbon Elite.
Built with clean architecture, free APIs only, and a battery-first rendering strategy.

**All features are free. No paid APIs. No subscriptions. No paywalls.**

---

## Features

- 🕐 Large time display with optional seconds ring
- 📅 Date with day of week
- 💪 Up to 4 configurable data fields: Steps, Heart Rate, Battery, Notifications, Calories, Floors, Body Battery, Stress, SpO2, Sunrise/Sunset
- 🌤 Weather (temperature + condition) via **yr.no** — free, no API key needed
- 🎨 5 accent color presets
- 🔋 Battery-first rendering: static layer cached, dynamic layer only redraws on change
- 🌑 AOD (Always-On Display): black background + white time only for AMOLED power savings
- 🌙 Moon phase via pure math (no API)

---

## Supported Watches

Flux runs on the **Forerunner 55 and 12 popular Garmin watches** (below). The list is kept
short on purpose so the store package stays small. The layout is designed for the 208 px
Forerunner 55 and scales to each screen (positions, gauges and icons).

Every pull request runs the simulator UI tests on one watch of each screen size and shape
(marked *CI test*), and CI combines their screenshots into one **ui-gallery** image.
On the Instinct 2, whose round sub-display covers part of the face, data field 2 is shown
in the sub-display and data field 3 is left out.

Want another watch? Add its Connect IQ id to `supported-devices.json` and run
`python3 scripts/ci/list-devices.py --supported` in the Connect IQ tester image (see CLAUDE.md 4.2b).

<!-- devices:start (generated: python3 scripts/ci/list-devices.py --readme) -->
| Screen | Shape | Display | Watches (Connect IQ id) |
|---|---|---|---|
| 176x176 | semioctagon | MIP | Instinct 2 (CI test) `instinct2` |
| 208x208 | round | MIP | Forerunner 55 (CI test) `fr55` |
| 260x260 | round | MIP | Forerunner 255 (CI test) `fr255`, fēnix 7 `fenix7` |
| 390x390 | round | AMOLED | Forerunner 165 `fr165`, Venu 3S `venu3s`, vívoactive 5 (CI test) `vivoactive5`, vívoactive 6 `vivoactive6` |
| 416x416 | round | AMOLED | epix Pro (Gen 2) 47mm `epix2pro47mm`, Forerunner 265 (CI test) `fr265` |
| 454x454 | round | AMOLED | Forerunner 965 (CI test) `fr965`, fēnix 8 47mm `fenix847mm`, Venu 3 `venu3` |
<!-- devices:end -->

---

## Architecture

See [CLAUDE.md](./CLAUDE.md) for full architecture rules, conventions, and AI usage guidelines.

```
FluxApp (lifecycle)
  └── FluxView (orchestrator)
        ├── StaticLayer   → drawn once, cached as Bitmap (ring bg, separators)
        └── DynamicLayer  → redrawn only on data change
              ├── TimeComponent
              ├── DateComponent
              ├── RingComponent      (steps progress arc)
              ├── MetricsComponent   (4 configurable fields)
              └── WeatherComponent

SensorCache   → single source of truth for all Garmin API reads
WeatherFetcher → loads weather from storage (pushed by phone on sync)
SettingsManager → only place that reads/writes user settings
```

**Key design decisions:**
- Components are **stateless** — they receive data, draw, return. No state stored inside.
- **SensorCache** is the only class that reads Garmin APIs. Never inside components.
- **SettingsManager** is the only class that reads `Application.Properties`.
- Weather is fetched by the phone on sync, not polled on a timer — zero battery cost on watch.

---

## Weather Setup (Free)

Weather works via **yr.no** — the Norwegian Meteorological Institute's free weather API.
No registration, no API key, no account needed.

The companion phone-side app (or a Garmin widget) pushes weather data to the watch on sync.
The watch only reads from local storage — the radio stays off.

Alternative: **Open-Meteo** (`https://api.open-meteo.com`) — also free, no key.

---

## Development Setup

### Prerequisites
- [Garmin Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) (free)
- VS Code + [Monkey C extension](https://marketplace.visualstudio.com/items?itemName=garmin.monkey-c)
- Java 17+

### Build
```bash
# In VS Code: Cmd/Ctrl+Shift+B → Build
# Or via CLI:
monkeyc -f monkey.jungle -o bin/flux.prg -y developer_key.der -d fenix8
```

### Simulate
```bash
connectiq  # Launches the Connect IQ simulator
# Then: File → Run → select bin/flux.prg
```

### Run on device
Transfer `bin/flux.prg` via Garmin Express or sideload via USB (see installation guide below).

---

## Installing on Your Garmin Watch

The easy way on any supported watch: install **Flux** from the Connect IQ store app on your phone.

To sideload a test build on a Forerunner 55 instead, download the pre-built `.prg` file from CI
and copy it to your watch. No developer tools needed.

### Step 1 — Download the PRG file

1. Go to the [**Actions tab**](https://github.com/nmluong93/garmin-watchface-flux/actions)
2. Click the latest successful run
3. Scroll to the bottom → **Artifacts** section
4. Click **`flux-fr55-prg`** to download
5. Unzip the downloaded file — you get `flux-fr55.prg`

### Step 2 — Copy to your watch

1. Connect your Forerunner 55 to your computer with its USB cable
2. It mounts as a USB drive

   > ⚠️ **Close Garmin Express completely first** (including the system tray / menu bar icon) — it locks the drive and blocks file access.

   > 🍎 **macOS users**: if the watch doesn't appear in Finder, download [OpenMTP](https://openmtp.ganeshrvel.com/) (free) — it's the most reliable way to access Garmin drives on Mac.

3. Open the watch drive and navigate to:
   ```
   GARMIN/APPS/
   ```
4. Copy `flux-fr55.prg` into that folder

### Step 3 — Activate on the watch

1. Safely eject the watch and unplug the USB cable
2. On your Forerunner 55:
   - Hold the **Up button**
   - Select **Watch Face**
   - Scroll to find **Flux**
   - Press **Select** to activate it

That's it — no app store, no phone pairing, no Garmin Express needed.

---

> **Other watches:** the store package covers every watch in [Supported Watches](#supported-watches).
> To sideload on another watch, build its `.prg` with the SDK, e.g.
> `monkeyc -f monkey.jungle -d venu3 -y developer_key.der -o flux-venu3.prg`.

---

## Project Conventions

All conventions, naming rules, architecture constraints, battery rules, and AI usage
guidelines are documented in **[CLAUDE.md](./CLAUDE.md)**.

When using AI assistants (Claude, Copilot, etc.) to contribute to this project,
always reference CLAUDE.md in your prompt.

---

## Contributing

1. Read `CLAUDE.md` fully before writing any code
2. Create a branch: `feature/my-feature` or `fix/my-fix`
3. Run the pre-commit checklist in CLAUDE.md Section 8.4
4. All features must satisfy the FREE CONSTRAINT (CLAUDE.md Section 7)
5. Submit a PR — CI will run architecture lint checks automatically

---

## License

MIT — free to use, fork, and modify.
