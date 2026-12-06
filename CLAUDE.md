# CLAUDE.md — Flux Garmin Watch Face

This file defines the **conventions, architecture rules, and AI usage guidelines** for the
`garmin-watchface-flux` project. All code generated or modified by Claude (or any AI assistant)
**must comply** with these rules before being committed.

---

## 1. Project Overview

**Flux** is a data-rich, battery-optimized Garmin Connect IQ watch face written in Monkey C.
It is inspired by Carbon Elite but built with clean architecture, free APIs only, and a
battery-first rendering strategy.

**Target devices**: every Connect IQ 3.2+ watch in `supported-devices.json` (AMOLED, MIP, LCD;
round, rectangle and semi-octagon screens from 156 to 466 px)
**Language**: Monkey C (Connect IQ SDK)
**Min SDK**: Connect IQ 4.2.0

---

## 2. Architecture Rules

### 2.1 Layered Rendering — NEVER mix concerns

```
FluxApp (lifecycle)
  └── FluxView (orchestrator)
        ├── StaticLayer  → drawn ONCE, cached as Bitmap
        └── DynamicLayer → drawn only when data changes
              └── Components (TimeComponent, MetricsComponent, etc.)
```

- **StaticLayer**: ring background, icons, separators — never changes at runtime
- **DynamicLayer**: time, steps, HR, weather — redrawn on data change only
- Components are **stateless renderers** — they receive data, draw it, return. No state stored inside.

### 2.2 Data Flow — One Direction Only

```
Garmin APIs / WeatherFetcher
      ↓
  SensorCache  (single source of truth, in-memory)
      ↓
  FluxView.onUpdate()
      ↓
  Components.draw(dc, data)
```

- **No component reads Garmin APIs directly** — always go through SensorCache
- **No component stores data** — it receives a snapshot from FluxView
- SensorCache is refreshed in `onUpdate()`, not in components

### 2.3 Settings Flow

```
User changes setting (phone or watch)
      ↓
  SettingsManager.load()  (called once in onShow/onSettingsChanged)
      ↓
  FluxView holds the settings object
      ↓
  Passed into components at draw time
```

- Never call `Application.getApp().getProperty()` inside a component
- SettingsManager is the **only** place that reads/writes persistent storage

---

## 3. File & Naming Conventions

### 3.1 File naming
- All source files: `PascalCase.mc` — e.g. `TimeComponent.mc`, `SensorCache.mc`
- One class per file. File name must match class name exactly.
- No abbreviations in file names (`WeatherFetcher.mc` not `WthFetch.mc`)

### 3.2 Class naming
- Classes: `PascalCase` — `FluxView`, `RingComponent`
- Variables: `camelCase` — `heartRate`, `batteryLevel`
- Constants: `SCREAMING_SNAKE_CASE` — `MAX_WEATHER_AGE_MS`
- Private fields: prefix with `_` — `_cachedBitmap`, `_lastUpdate`

### 3.3 Method naming
- Draw methods: `draw(dc, data)` — always this signature for components
- Lifecycle methods: match Garmin SDK names exactly — `onUpdate`, `onPartialUpdate`, `onShow`
- Data methods: `get*` / `set*` / `fetch*` — e.g. `getHeartRate()`, `fetchWeather()`
- Boolean methods: `is*` / `has*` — e.g. `isWeatherEnabled()`, `hasValidData()`

---

## 4. Battery & Performance Rules

These are **non-negotiable**. Any code that violates these will be rejected.

### 4.1 Rendering
- ✅ Cache static elements as `Bitmap` in `onShow()`, reuse in `onUpdate()`
- ✅ Use `onPartialUpdate()` for seconds — redraw the seconds region only
- ✅ AOD path must use black background + white time only (AMOLED pixel savings)
- ❌ Never call `dc.clear()` + full redraw every second — use dirty regions
- ❌ Never create new objects inside `onUpdate()` or `onPartialUpdate()` — allocate in `onShow()`

### 4.2 Network / Weather
- ✅ Trigger weather fetch on phone sync event (`onStorageChanged`) only
- ✅ Respect `MAX_WEATHER_AGE_MS = 30 * 60 * 1000` — do not fetch more often
- ❌ Never start a timer purely for network polling
- ❌ Never fetch weather inside `onUpdate()` draw loop

### 4.2b Screen sizes
- ✅ Write layout offsets in 208 px design units (Forerunner 55) and scale them with
  `LayoutUtils.scale(dc, value)`; icons zoom with `LayoutUtils.getIconScale(dc)`
- ✅ Adding a watch: regenerate `supported-devices.json` with
  `scripts/ci/list-devices.py --supported`, then the manifest and README table
  (`--readme`); a new screen size needs one `simulatorTest` watch, and
  `scripts/fonts/make-fonts.py` gives it the Rajdhani fonts for its screen size
- ❌ No raw pixel offsets like `cx + 72` — `tests/test_supported_devices.py` rejects them

### 4.3 Memory
- ✅ Release bitmaps and resources in `onHide()`
- ✅ Prefer primitive types over objects where possible
- ❌ No recursive functions
- ❌ No dynamic arrays that grow unbounded at runtime

---

## 5. Settings & Extensibility Rules

- All user-facing settings are defined in `resources/settings/settings.xml`
- Each setting has a default value that works without any user configuration
- Adding a new data field: add to `MetricsComponent`, expose in `settings.xml` — no other files change
- Adding a new color theme: add to `ColorUtils.mc` preset list only
- Settings keys are defined as constants in `SettingsManager.mc` — never hardcode strings elsewhere

---

## 6. Code Quality Rules

### 6.1 Comments
- Every class must have a one-line `// Purpose:` comment at the top
- Every public method must have a comment explaining inputs/outputs
- No commented-out dead code in commits

### 6.2 Error handling
- All network callbacks must handle `null` response gracefully
- Wrap `Storage.getValue()` calls — always provide a default
- Never let a draw method throw — wrap in try/catch with silent fallback

### 6.3 Formatting
- Indent: 4 spaces (no tabs)
- Max line length: 100 characters
- Opening brace on same line: `function draw(dc) {`
- One blank line between methods

---

## 7. FREE Implementation Constraint (HARD RULE)

**Every feature in this project must be implementable and operable at zero cost.**
This is a non-negotiable project constraint — not a preference.

### 7.1 What "free" means
| Category | Rule |
|---|---|
| **APIs** | Only free-tier APIs with no credit card required: yr.no, Open-Meteo |
| **API keys** | No hardcoded keys. If a user-supplied key is optional, it goes in settings |
| **Weather** | yr.no (no key) or Open-Meteo (no key) — never OWM OneCall 3.0+ as default |
| **Icons** | ASCII/Unicode symbols only — no paid icon packs or CDN assets |
| **Fonts** | Garmin built-in fonts, or free SIL OFL fonts bundled as bitmap fonts (Rajdhani: `assets/fonts/`, generated into `resources-fonts/` by `scripts/fonts/make-fonts.py`) — no paid or restricted typefaces |
| **Features** | All settings and features unlocked for all users — no paywall, no pro tier |
| **Services** | No backend server, no subscription, no account required |
| **SDK** | Connect IQ SDK is free — no paid tooling |

### 7.2 What AI must check before writing code
- **"Does this require a paid API or service?"** — If yes, find a free alternative or skip the feature
- **"Does this hardcode an API key?"** — Never. Keys in settings only, clearly optional
- **"Does this require a backend?"** — No. Watch + phone only
- **"Does this consume quota that could run out?"** — Minimize; prefer yr.no (unlimited)

### 7.3 Free weather implementation
```
// CORRECT: yr.no — free, no key, REST JSON
// URL format: https://api.met.no/weatherapi/locationforecast/2.0/compact?lat={lat}&lon={lon}
// Header required: User-Agent: garmin-watchface-flux/1.0 contact@example.com

// CORRECT: Open-Meteo — free, no key
// URL: https://api.open-meteo.com/v1/forecast?latitude={lat}&longitude={lon}&current_weather=true

// WRONG: OpenWeatherMap OneCall 3.0 — requires credit card even on free tier
// WRONG: Any API that requires account signup as a prerequisite to basic use
```

---

## 8. AI Usage Guidelines (Claude / Copilot)

When using AI to generate or modify code in this project:

### 8.1 Always provide context
- Tell the AI which layer you are working in (StaticLayer, DynamicLayer, component, provider)
- Paste the relevant interface/signature so the AI matches it exactly
- Reference this CLAUDE.md explicitly: *"Follow CLAUDE.md — especially Sections 4, 5, and 7"*

### 8.2 What AI must NOT do
- ❌ Add network calls inside components or layers
- ❌ Store state inside components
- ❌ Create helper classes that bypass SensorCache
- ❌ Use `Application.Properties` outside SettingsManager
- ❌ Add timers for network polling
- ❌ Change the draw lifecycle method signatures
- ❌ Introduce any paid API, service, or asset (Section 7 — FREE CONSTRAINT)
- ❌ Hardcode API keys, URLs with embedded tokens, or account identifiers
- ❌ Add a "pro" or "premium" feature gate of any kind
- ❌ Allocate objects inside `onUpdate()` or `onPartialUpdate()`
- ❌ Call `dc.clear()` + full redraw every second

### 8.3 What AI MUST do
- ✅ Wrap all network callbacks in try/catch with graceful fallback
- ✅ Wrap all `Storage.getValue()` with null check and default value
- ✅ Comment every class with `// Purpose:` at the top
- ✅ Follow Section 3 naming conventions exactly
- ✅ Place each class in the correct folder per Section 9
- ✅ Release resources in `onHide()` via FluxView
- ✅ Use yr.no or Open-Meteo for weather — never a paid API
- ✅ Justify any new dependency with "FREE CONSTRAINT: [reason it's free]" comment

### 8.4 Pre-commit AI output checklist
- [ ] Class in correct folder per Section 9?
- [ ] Battery rules (Section 4) followed?
- [ ] Naming conventions (Section 3) consistent?
- [ ] Settings only through SettingsManager?
- [ ] Sensor data only through SensorCache?
- [ ] try/catch on all network callbacks?
- [ ] Resources released in onHide()?
- [ ] FREE CONSTRAINT (Section 7) satisfied — no paid API or service?
- [ ] No hardcoded API key or token?
- [ ] No object allocation in draw loop?
- [ ] Layout offsets in 208 px design units, scaled with `LayoutUtils` — never raw pixels?
- [ ] Work done on a branch, and every Simulator Tests job is green before merging to `main` (Section 8.7)?

### 8.5 Preferred AI prompts for this project
```
// Template — paste this when asking AI to add a feature:

"In garmin-watchface-flux, following all rules in CLAUDE.md:

Layer: [components / data / layers / utils / settings]
Task: Add [ClassName] that [describe what it does].

Constraints:
- Stateless renderer (if component): receives (dc, snapshot), draws, returns
- No Garmin API calls — data comes from SensorSnapshot only
- No network calls — only WeatherFetcher may fetch
- No paid APIs or services — FREE CONSTRAINT applies
- No object allocation inside draw methods
- Follow naming conventions in Section 3
- Add // Purpose: comment and try/catch where needed"
```

### 8.6 Architecture violation examples (reject these)
```monkeyc
// ❌ WRONG: component reads sensor directly
class BadComponent {
    function draw(dc, snapshot) {
        var hr = Activity.getActivityInfo().currentHeartRate; // VIOLATION: Section 2.2
    }
}

// ❌ WRONG: network in component
class BadWeather {
    function draw(dc, snapshot) {
        Communications.makeWebRequest("https://api.openweathermap.org...", // VIOLATION: Sections 2.2 + 4.2 + 7
    }
}

// ❌ WRONG: settings read outside SettingsManager
class BadLayer {
    function draw(dc) {
        var color = Application.Properties.getValue("color"); // VIOLATION: Section 2.3
    }
}

// ✅ CORRECT: stateless, snapshot-driven, no violations
class GoodComponent {
    function draw(dc as Dc, snapshot as SensorSnapshot) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(100, 100, Graphics.FONT_TINY, snapshot.steps.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER);
    }
}
```

---

## 8. Git Conventions

- Branch naming: `feature/`, `fix/`, `refactor/`, `docs/` prefixes
- Commit messages: imperative mood, max 72 chars — `Add WeatherComponent with yr.no fallback`
- Never commit: `.idea/`, `bin/`, `*.prg`, `*.iq` build artifacts
- PR description must reference which CLAUDE.md sections were followed

### 8.7 Branch + simulator workflow (HARD RULE)

Every new feature, fix, or refactor follows this flow. No exceptions, including for AI assistants.

1. **Never commit directly to `main`.** Create a branch from the latest `main`
   with the prefixes above (`feature/…`, `fix/…`, `refactor/…`, `docs/…`).
2. **Run the fast checks locally** before pushing: `pytest tests/` (includes the
   FR55 compatibility test, `tests/test_fr55_compat.py`).
3. **Push the branch and open a pull request into `main`.** The PR triggers the
   `Build Check` workflow, including **Simulator Tests (<watch>)**: unit tests, layout
   tests (`source/tests/LayoutTest.mc`) and a smoke launch with a screenshot, on Garmin's
   official device profile of one watch per screen size and shape (`simulatorTest` in
   `supported-devices.json`, e.g. Forerunner 55). **UI Gallery** combines the screenshots.
4. **Merge only when every CI job is green on the PR's latest commit**: Test Suite,
   Architecture Lint, every **Simulator Tests (…)** job, and Build PRG.
   - A failing simulator job (Symbol Not Found, Out Of Memory, unhandled exception,
     failed `(:test)`) blocks the merge. Fix it on the branch and push again.
   - Never skip, disable, or weaken a test to get green.
5. **New features that read a device API** must add or extend a simulator unit test
   (`source/tests/*.mc`) that exercises the new code path on `fr55`. Optional device
   members must be checked with `has` (see `tests/test_fr55_compat.py`).
6. Install a `.prg` on the watch only from a green CI run on `main`.

---

## 9. Folder Structure (canonical)

```
garmin-watchface-flux/
├── CLAUDE.md                        ← This file
├── README.md
├── manifest.xml                     ← App metadata, permissions, devices
├── supported-devices.json           ← Supported watches + simulator test picks
├── monkey.jungle                    ← Build configuration
├── source/
│   ├── app/
│   │   └── FluxApp.mc               ← Entry point
│   ├── watchface/
│   │   └── FluxView.mc              ← Main orchestrator
│   ├── layers/
│   │   ├── StaticLayer.mc           ← Cached background layer
│   │   └── DynamicLayer.mc          ← Live data layer
│   ├── components/
│   │   ├── TimeComponent.mc
│   │   ├── DateComponent.mc
│   │   ├── MetricsComponent.mc
│   │   ├── WeatherComponent.mc
│   │   └── RingComponent.mc
│   ├── data/
│   │   ├── SensorCache.mc
│   │   ├── SensorSnapshot.mc        ← Immutable data bag passed to components
│   │   └── WeatherFetcher.mc
│   ├── settings/
│   │   └── SettingsManager.mc
│   └── utils/
│       ├── DrawUtils.mc
│       ├── LayoutUtils.mc           ← Scales the 208 px design to any screen
│       ├── FontUtils.mc             ← Loads the Rajdhani fonts (falls back to built-in)
│       └── MathUtils.mc
├── assets/fonts/                    ← Rajdhani TTFs + OFL licence (font sources)
├── resources-fonts/s<size>/         ← Generated bitmap fonts per screen size (monkey.jungle)
├── resources/
│   ├── drawables/
│   │   └── launcher_icon.png
│   ├── layouts/
│   │   └── WatchFaceLayout.xml
│   └── settings/
│       ├── settings.xml
│       └── properties.xml
└── .github/
    └── workflows/
        └── build.yml
```
