# ⚡ Garmin Watchface Flux

A family of **battery-optimized** Garmin Connect IQ watch faces built from one codebase.
Built with clean architecture, free APIs only, and a battery-first rendering strategy.

| Store app | Face folder | Look |
|---|---|---|
| **Flux** | [`faces/flux`](faces/flux) | Data-rich, inspired by Carbon Elite: Rajdhani time, 4 configurable fields, weather, gauges |
| **Flux Minimal** | [`faces/minimal`](faces/minimal) | Zone arcs: green date, big Rajdhani time (same font as Flux), heart rate in its zone colour beside a 5-zone edge arc, steps beside a goal arc, battery under them |

Every face is its own Connect IQ store app (own manifest, app id and icon). Data, settings,
field formatting and the draw lifecycle are shared, so redesigning one face, or adding a new
one, can't change another. See [faces/README.md](faces/README.md) to add a face.

**All features are free. No paid APIs. No subscriptions. No paywalls.**

---

## Features (Flux)

- 🕐 Large time display with optional seconds ring
- 📅 Date with day of week
- 💪 Up to 6 configurable data fields (Flux: 4 around the time + 2 side gauges, each can be None): Steps, Heart Rate, Battery, Notifications, Calories, Floors, Body Battery, Stress, SpO2, Sunrise/Sunset
- 🌤 Weather (temperature + condition) via **yr.no** — free, no API key needed
- 🎨 5 accent color presets
- 🔋 Battery-first rendering: static layer cached, dynamic layer only redraws on change
- 🌑 AOD (Always-On Display): black background + white time only for AMOLED power savings
- 🌙 Moon phase via pure math (no API)

---

## Supported Watches

Flux runs on **119 Garmin watches**: every Connect IQ watch that supports watch faces and
Connect IQ 3.2 or newer. The layout is designed for the 208 px Forerunner 55 and scales to
each screen (positions, gauges and icons), so it looks the same from the 156 px Instinct 2S
to the 466 px fēnix 9 Pro.

Every pull request runs the simulator UI tests on one watch of each screen size and shape
(marked *CI test*) for every face, and CI combines their screenshots into one
**ui-gallery-&lt;face&gt;** image per face.
Older watches (Connect IQ 1.x–3.1, e.g. Forerunner 45, fēnix 5) can't run it.
On watches with a round sub-display (Instinct 2/3/E/Crossover, Descent G1), Flux shows data
field 2 in the sub-display and leaves out field 3, because the sub-display covers it;
Flux Minimal shows the day and date in the sub-display.

<!-- devices:start (generated: python3 scripts/ci/list-devices.py --readme) -->
| Screen | Shape | Display | Watches (Connect IQ id) |
|---|---|---|---|
| 163x156 | semioctagon | MIP | Instinct 2S (CI test) `instinct2s` |
| 166x166 | semioctagon | MIP | Instinct E 40mm (CI test) `instincte40mm` |
| 176x176 | semioctagon | MIP | Descent G1 (CI test) `descentg1`, Instinct 2 `instinct2`, Instinct 2X Solar `instinct2x`, Instinct 3 Solar `instinct3solar45mm`, Instinct Crossover `instinctcrossover`, Instinct E 45mm `instincte45mm` |
| 208x208 | round | MIP | Forerunner 55 (CI test) `fr55` |
| 218x218 | round | MIP | Captain Marvel `legacyherocaptainmarvel`, Forerunner 255s `fr255s`, Forerunner 255s Music `fr255sm`, Rey `legacysagarey`, vívoactive 4S (CI test) `vivoactive4s` |
| 240x240 | rectangle | LCD | Venu Sq (CI test) `venusq`, Venu Sq. Music Edition `venusqm` |
| 240x240 | round | MIP | Descent Mk2 S `descentmk2s`, Forerunner 245 `fr245`, Forerunner 245 Music `fr245m`, Forerunner 645 Music `fr645m`, Forerunner 745 `fr745`, Forerunner 945 `fr945`, Forerunner 945 LTE `fr945lte`, fēnix 5 Plus `fenix5plus`, fēnix 5S Plus `fenix5splus`, fēnix 5X Plus `fenix5xplus`, fēnix 6S `fenix6s`, fēnix 6S Pro `fenix6spro`, fēnix 7S `fenix7s`, fēnix 7S Pro `fenix7spro`, MARQ Adventurer `marqadventurer`, MARQ Athlete `marqathlete`, MARQ Aviator `marqaviator`, MARQ Captain `marqcaptain`, MARQ Commander `marqcommander`, MARQ Driver `marqdriver`, MARQ Expedition `marqexpedition`, MARQ Golfer `marqgolfer`, vívoactive 3 Music (CI test) `vivoactive3m` |
| 260x260 | round | MIP | Darth Vader `legacysagadarthvader`, First Avenger `legacyherofirstavenger`, Forerunner 255 `fr255`, Forerunner 255 Music `fr255m`, Forerunner 955 `fr955`, fēnix 6 `fenix6`, fēnix 6 Pro `fenix6pro`, fēnix 7 `fenix7`, fēnix 7 Pro `fenix7pro`, fēnix 7 Pro - Solar Edition (no Wi-Fi) `fenix7pronowifi`, fēnix 8 Solar 47mm `fenix8solar47mm`, fēnix 9 Pro Solar 47mm `fenix9prosolar47mm`, vívoactive 4 (CI test) `vivoactive4` |
| 280x280 | round | MIP | Descent Mk2 `descentmk2`, Enduro (CI test) `enduro`, Enduro 3 `enduro3`, Enduro 4 `enduro4`, fēnix 6X Pro `fenix6xpro`, fēnix 7X `fenix7x`, fēnix 7X Pro `fenix7xpro`, fēnix 7X Pro - Solar Edition (no Wi-Fi) `fenix7xpronowifi`, fēnix 8 Solar 51mm `fenix8solar51mm`, fēnix 9 Pro Solar 51mm `fenix9prosolar51mm` |
| 320x360 | rectangle | AMOLED | Venu Sq 2 (CI test) `venusq2`, Venu Sq 2 Music `venusq2m` |
| 360x360 | round | AMOLED | Forerunner 265s `fr265s`, Venu 2S (CI test) `venu2s` |
| 390x390 | round | AMOLED | Approach S50 `approachs50`, Approach S70 42mm `approachs7042mm`, D2 Air (CI test) `d2air`, Descent G2 `descentg2`, Descent Mk3 43mm `descentmk343mm`, epix Pro (Gen 2) 42mm `epix2pro42mm`, Forerunner 165 `fr165`, Forerunner 165 Music `fr165m`, Forerunner 170 `fr170`, Forerunner 170 Music `fr170m`, Forerunner 570 42mm `fr57042mm`, Forerunner 70 `fr70`, Instinct 3 AMOLED 45mm `instinct3amoled45mm`, Instinct Crossover AMOLED `instinctcrossoveramoled`, MARQ (Gen 2) Athlete `marq2`, MARQ (Gen 2) Aviator `marq2aviator`, Venu `venu`, Venu 3S `venu3s`, Venu 4 41mm `venu441mm`, Venu Mercedes-Benz Collection `venud`, vívoactive 5 `vivoactive5`, vívoactive 6 `vivoactive6` |
| 416x416 | round | AMOLED | Approach S72 43mm `approachs7243mm`, D2 Air X10 `d2airx10`, D2 Mach 1 `d2mach1`, epix (Gen 2) `epix2`, epix Pro (Gen 2) 47mm `epix2pro47mm`, Forerunner 265 `fr265`, fēnix 8 43mm `fenix843mm`, fēnix 9 43mm `fenix943mm`, fēnix 9 Pro 43mm `fenix9pro43mm`, fēnix E `fenixe`, Instinct 3 AMOLED 50mm `instinct3amoled50mm`, Venu 2 (CI test) `venu2`, Venu 2 Plus `venu2plus` |
| 448x486 | rectangle | AMOLED | Venu X1 (CI test) `venux1` |
| 454x454 | round | AMOLED | Approach S70 47mm `approachs7047mm`, Approach S72 47mm `approachs7247mm`, D2 Mach 2 `d2mach2`, D2 Mach 2 Pro `d2mach2pro`, Descent Mk3i 51mm `descentmk351mm`, epix Pro (Gen 2) 51mm `epix2pro51mm`, Forerunner 570 47mm `fr57047mm`, Forerunner 965 (CI test) `fr965`, Forerunner 970 `fr970`, fēnix 8 47mm `fenix847mm`, fēnix 8 Pro 47mm `fenix8pro47mm`, fēnix 9 47mm `fenix947mm`, fēnix 9 Pro 47mm `fenix9pro47mm`, MARQ (Gen 3) Athlete `marq3`, Venu 3 `venu3`, Venu 4 45mm `venu445mm` |
| 466x466 | round | AMOLED | fēnix 9 Pro 51mm (CI test) `fenix9pro51mm` |
<!-- devices:end -->

---

## Architecture

See [CLAUDE.md](./CLAUDE.md) for full architecture rules, conventions, and AI usage guidelines.

```
source/  (shared by every store app)
  FluxApp (lifecycle)
    └── FluxView (orchestrator: data refresh, settings, lifecycle)
          └── FaceDesign ← FaceFactory.create()   one face per app
                └── BaseFace (static cache, always-on, partial updates; faces fill in hooks)
  SensorCache     → single source of truth for all Garmin API reads
  WeatherFetcher  → loads weather from storage (pushed by phone on sync)
  SettingsManager → only place that reads/writes user settings
  FieldFormatter  → text and icon of every data field (steps "6.8k", battery "72%", ...)
resources/settings/settings.xml → one settings page for every face (same features)
  utils/          → LayoutUtils (208 px design scaling), FontUtils, DrawUtils, MathUtils

faces/flux/     (store app "Flux")
  FluxFace → StaticLayer (cached ticks) + DynamicLayer
               ├── TimeComponent, DateComponent, RingComponent
               ├── MetricsComponent (4 configurable fields)
               └── WeatherComponent
faces/minimal/  (store app "Flux Minimal")
  MinimalFace → MinimalTimeBlock + MinimalGauges (edge arcs: heart rate zones, progress)
                + MinimalIconText (field 3, weather, bottom field)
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
Each face has its own jungle file (in VS Code, set **Monkey C: Jungle Files** to the face
you work on, e.g. `faces/minimal/monkey.jungle`).
```bash
monkeyc -f faces/flux/monkey.jungle -o bin/flux.prg -y developer_key.der -d fenix8
monkeyc -f faces/minimal/monkey.jungle -o bin/minimal.prg -y developer_key.der -d fenix8
```

### Simulate
```bash
connectiq  # Launches the Connect IQ simulator
# Then: File → Run → select bin/flux.prg (or bin/minimal.prg)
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
4. Click **`flux-fr55-prg`** (or **`minimal-fr55-prg`** for Flux Minimal) to download
5. Unzip the downloaded file — you get `flux-fr55.prg` (or `minimal-fr55.prg`)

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
> `monkeyc -f faces/flux/monkey.jungle -d venu3 -y developer_key.der -o flux-venu3.prg`.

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
