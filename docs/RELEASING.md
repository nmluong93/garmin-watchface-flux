# Releasing the Flux watch faces to the Connect IQ store

The **Release** workflow (`.github/workflows/release.yml`) runs the tests, builds for
**every face** in `faces/` (each one its own store app) the store package (`.iq`) for every
watch in `supported-devices.json` and a sideload file (`.prg`) for the Forerunner 55
(built with `scripts/ci/package-store.sh`), and attaches them to a GitHub Release:
`flux-<version>.iq`, `flux-beta-<version>.iq`, `flux-fr55-<version>.prg`,
`minimal-<version>.iq`, `minimal-fr55-<version>.prg`, ...
Each face's package (and the beta package) is built in its own parallel job, so a
release takes about as long as one face's build (~4 min).
Garmin has no upload API, so the store upload is done by hand, once per face.
All faces are signed with the same developer key.

**First upload of a new face** (e.g. Flux Minimal): upload `<face>-<version>.iq` as a
new app in the developer dashboard. Its app id is in `faces/<face>/manifest.xml`; keep it
for every later update.

Everything here is free: GitHub Actions, GitHub Releases, the Garmin developer account
and Connect IQ store uploads (beta or public).

## One-time setup

1. **Signing key.** Every upload of this app must be signed with the same key.
   Keep a safe backup of `flux-developer-key.der`; if it is lost, the store app can
   never be updated again (you would have to publish a new app).
2. **Add the key to GitHub.** In the repository: *Settings → Secrets and variables →
   Actions → New repository secret*. Name: `CIQ_DEVELOPER_KEY`. Value: the whole
   contents of `CIQ_DEVELOPER_KEY.txt` (the base64 of the `.der` key, one line).
3. **Garmin developer account.** Sign in at https://apps.garmin.com/en-US/developer/upload
   with your normal Garmin account and accept the developer agreement.

## Make a release

1. On GitHub: *Actions → Release → Run workflow*, enter a version such as `1.0.0`
   (each store upload needs a higher version than the last), and run it.
   Or push a tag: `git tag v1.0.0 && git push origin v1.0.0`.
   Or push a branch named `release/1.0.0` from `main`.
2. When it finishes, open *Releases* and download the file you need:
   - `flux-beta-<version>.iq`: upload as a **Beta app** (only you can see it, no review).
   - `flux-<version>.iq`: upload as the public app (Garmin reviews it first).
   The two have different app ids, so they are separate store entries and can both exist.

## Upload as a private beta (first time)

1. Go to https://apps.garmin.com/en-US/developer/upload and choose `flux-beta-<version>.iq`.
2. Tick the **Beta app** option, so only your account can see and install it.
   Beta apps are not reviewed by Garmin.
3. Fill in the name, a short description and a screenshot (the simulator screenshot
   from CI works), with category *Watch Faces*, then submit.

## Install the beta on the watch

1. Open the developer dashboard (https://apps.garmin.com/developer/dashboard), open
   the app (beta apps are listed at the bottom of *Uploaded Apps*) and copy its link.
2. Open that link **on your phone**; it opens the Connect IQ app. Install it while
   signed in with the same Garmin account. It may show as "pending"; that is normal.
3. Delete any sideloaded copy from the watch (`GARMIN/APPS/*.prg` over USB) so you do
   not have two Flux faces.
4. Settings now appear in the Connect IQ app: *My Device → Watch Faces → Flux → Settings*.

## Later updates

Run the Release workflow with a higher version, then on the dashboard open the app and
choose *Upload new version* with the new `.iq`.
