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
Fenix 7, Fenix 7S, Fenix 7X, Fenix 7 Pro, Forerunner 255/255S/955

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
Transfer `bin/flux.prg` via Garmin Express or sideload via USB.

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
