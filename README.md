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

## Supported Devices

### AMOLED
Fenix 8, Fenix 8S, Fenix 7 Pro AMOLED, Epix 2, Epix 2 Pro (42/47/51mm),
Venu 3, Venu 3S, Vivoactive 5, Forerunner 265/265S/965, Enduro 3

### MIP
Fenix 7, Fenix 7S, Fenix 7X, Fenix 7 Pro, **Forerunner 55**, Forerunner 255/255S/955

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

No developer tools needed — just download the pre-built `.prg` file from CI and copy it to your watch.

### Step 1 — Download the PRG file

1. Go to the [**Actions tab**](https://github.com/nmluong93/garmin-watchface-flux/actions)
2. Click the latest successful run
3. Scroll to the bottom → **Artifacts** section
4. Click **`flux-forerunner55-prg`** to download
5. Unzip the downloaded file — you get `flux-forerunner55.prg`

### Step 2 — Copy to your watch

1. Connect your Forerunner 55 to your computer with its USB cable
2. It mounts as a USB drive

   > ⚠️ **Close Garmin Express completely first** (including the system tray / menu bar icon) — it locks the drive and blocks file access.

   > 🍎 **macOS users**: if the watch doesn't appear in Finder, download [OpenMTP](https://openmtp.ganeshrvel.com/) (free) — it's the most reliable way to access Garmin drives on Mac.

3. Open the watch drive and navigate to:
   ```
   GARMIN/APPS/
   ```
4. Copy `flux-forerunner55.prg` into that folder

### Step 3 — Activate on the watch

1. Safely eject the watch and unplug the USB cable
2. On your Forerunner 55:
   - Hold the **Up button**
   - Select **Watch Face**
   - Scroll to find **Flux**
   - Press **Select** to activate it

That's it — no app store, no phone pairing, no Garmin Express needed.

---

> **Note for other devices:** The CI currently builds for Forerunner 55. To build for another supported device (e.g. Fenix 7, Venu 3), fork the repo and change `--device forerunner55` in the `build-prg` CI job, or build locally with the SDK.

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
