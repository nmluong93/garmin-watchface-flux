# Flux Watch Face — Build Errors & Fix Log

This file tracks every compiler error encountered in the CI `build-prg` job and the
corresponding fix applied. Use it as a reference when resuming work.

---

## Current Status

**Last known failing run**: `47118872748` (commit `de16351`)

**Errors in that run** (3 remaining — fixes applied but NOT YET PUSHED):

| File | Line | Error | Fix Applied |
|---|---|---|---|
| `MetricsComponent.mc` | 34 | `Cannot find symbol ':FIELD_STEPS' on class definition '$.SettingsManager'` | Moved FIELD_* constants to module-level in SettingsManager.mc; updated all references in MetricsComponent.mc |
| `WeatherFetcher.mc` | 74 | `Cannot find symbol ':KEY_WEATHER_TEMP' on type 'self'` | Renamed storage-key constants to `WX_KEY_*` at module level; updated all usages in `loadFromStorage()` and `storeWeatherData()` |
| `MathUtils.mc` | 23 | `Cannot perform operation 'mod' on types 'Float' and 'Float'` | Replaced `daysSince % synodicMonth` with `daysSince - (Math.floor(daysSince / synodicMonth).toFloat() * synodicMonth)` |

**Next step**: commit and push these three files, then watch CI.

---

## Files Changed But Not Yet Pushed

- `source/settings/SettingsManager.mc`
- `source/components/MetricsComponent.mc`
- `source/data/WeatherFetcher.mc`
- `source/utils/MathUtils.mc`

---

## All Errors Fixed (Chronological)

### 1. manifest.xml — Invalid permission: `Location`
**Error**: `Invalid permission provided: Location`
**Fix**: Change `Location` → `Positioning` (correct Connect IQ permission ID for GPS)

### 2. manifest.xml — Invalid permission: `Fit`
**Error**: `The following permission is invalid for app type 'watchface': 'Fit'`
**Fix**: Remove `Fit` and `FitContributor` permissions entirely

### 3. monkey.jungle — Unknown device qualifiers
**Error**: `'fenix8' is not a valid device / family qualifier` (and many others)
**Fix**: Remove all device-specific `resourcePath` lines except `forerunner55`. SDK only knows the one device installed in `device-definitions/`.

### 4. Missing launcher icon
**Error**: `Could not resolve launcher_icon.png`
**Fix**: Create `resources/drawables/launcher_icon.png` as a 40×40 pixel PNG

### 5. compiler.json — Invalid launcher icon resolution
**Error**: `Invalid device configuration launcher icon resolution`
**Fix**: Change `"launcherIconSize": 40` → `"launcherIcon": {"width": 40, "height": 40}` in `device-definitions/forerunner55/compiler.json`

### 6. compiler.json — Null orientation
**Error**: `Cannot invoke "Device$Orientation.name()" because getOrientation() is null`
**Fix**: Add `"orientation": "round"` to `compiler.json`

### 7. Missing strings resource
**Error**: `A string resource matching the provided app name can't be found`
**Fix**: Create `resources/strings/strings.xml` with `<string id="AppName">Flux</string>`

### 8. SensorSnapshot — Too many arguments
**Error**: `Too many arguments passed to method 'initialize'. Only 9 arguments are allowed.` (SensorSnapshot.mc:50)
**Fix**: Refactor `SensorSnapshot.initialize()` to accept a single `Dictionary` parameter. Update `SensorCache.mc` to use `{:key => value, ...}` construction.

### 9. WeatherComponent — Undefined Weather constants
**Error**: `Undefined symbol ':CONDITION_OVERCAST'`
**Fix**: Remove `import Toybox.Weather`. Replace all `Weather.CONDITION_*` constants with WMO numeric code comparisons. `CONDITION_*` constants are not available on FR55.

### 10. SensorCache — Undefined `getSunriseTime`
**Error**: `Undefined symbol ':getSunriseTime'`
**Fix**: Remove `Weather.getSunriseTime` call and `import Toybox.Weather` from SensorCache.mc

### 11. SensorCache — Undefined `getPulseOxHistory`
**Error**: `Undefined symbol ':getPulseOxHistory'`
**Fix**: Guard call with `if (SensorHistory has :getPulseOxHistory) { ... }`

### 12. WeatherFetcher — Wrong Storage module path
**Error**: `Cannot resolve module '$.Toybox.Storage'`
**Fix**: Replace `import Toybox.Storage` with `import Toybox.Application`. Change all `Storage.getValue/setValue` to `Application.Storage.getValue/setValue`.

### 13. MetricsComponent — Class constant not accessible as static
**Error**: `Cannot find symbol ':FIELD_STEPS' on class definition '$.SettingsManager'`
**Root cause**: Monkey C `const` declared inside a class body cannot be accessed as `ClassName.CONST` from other classes.
**Fix**: Move all `FIELD_*` constants to **module level** (outside any class) in `SettingsManager.mc`. Update all `SettingsManager.FIELD_*` references to bare `FIELD_*` in `MetricsComponent.mc`.

### 14. WeatherFetcher — Old constant names after rename
**Error**: `Cannot find symbol ':KEY_WEATHER_TEMP' on type 'self'`
**Root cause**: Constants were renamed to `WX_KEY_*` at module level but method bodies still used old names.
**Fix**: Update all usages in `loadFromStorage()` and `storeWeatherData()` to `WX_KEY_TEMP`, `WX_KEY_CONDITION`, `WX_KEY_HUMIDITY`, `WX_KEY_TIMESTAMP`.

### 15. MathUtils — Float modulo not supported
**Error**: `Cannot perform operation 'mod' on types 'Float' and 'Float'` (MathUtils.mc:23)
**Root cause**: Monkey C `%` operator does not work on `Float` types.
**Fix**: Replace `daysSince % synodicMonth` with:
```monkeyc
daysSince - (Math.floor(daysSince / synodicMonth).toFloat() * synodicMonth)
```

---

## Monkey C Gotchas (Learned in This Session)

| Gotcha | Detail |
|---|---|
| `initialize()` max args | Only 9 arguments allowed. Use a `Dictionary` parameter for classes with many fields. |
| Class `const` not static | `public const FOO = 1` inside a class is NOT accessible as `MyClass.FOO` from other classes. Use module-level `const` instead. |
| Float `%` not supported | Use `x - (Math.floor(x / y).toFloat() * y)` instead of `x % y` for floats. |
| `Toybox.Weather` on FR55 | `Weather.CONDITION_*` constants and `Weather.getSunriseTime()` don't exist on Forerunner 55. Use WMO numeric codes instead. |
| `Toybox.Storage` | The correct path is `Application.Storage`, not `Toybox.Storage`. |
| `SensorHistory.getPulseOxHistory` | Not available on all devices — guard with `SensorHistory has :getPulseOxHistory`. |
| Permissions for `watchface` type | Valid: `Background`, `Communications`, `Positioning`, `SensorHistory`, `UserProfile`. Invalid: `Fit`, `Location`, `FitContributor`. |
| compiler.json `launcherIcon` | Must be `{"width": N, "height": N}` object — not a plain integer. |
| compiler.json `orientation` | Required field — set to `"round"` for round-display devices. |
| monkey.jungle device qualifiers | Only devices with definitions in `~/.Garmin/ConnectIQ/Devices/{id}/` are valid qualifiers. |

---

## Device Target

**Forerunner 55** (`forerunner55`)
- Display: 208×208, round, MIP
- `bitsPerPixel`: 4 (8-color palette)
- `deviceFamily`: `round-208x208`
- `launcherIcon`: 40×40
- Connect IQ: 4.1.7
- No emoji support on MIP display — use ASCII text labels only

---

## CI Job

- Repo: check GitHub Actions for the latest run
- Job name: `build-prg`
- Artifact produced (when passing): `flux-forerunner55.prg`
- Workflow file: `.github/workflows/build.yml`
