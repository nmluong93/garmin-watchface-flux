#!/bin/bash
# Purpose: Run the Connect IQ simulator headless (Xvfb) and test the watch face on a device.
#
#   1. Unit tests: build with (:test) code and run `monkeydo <prg> <device> -t`.
#   2. Smoke test: build the normal app, launch it in the simulator for SMOKE_SECONDS
#      and fail on any runtime error (crash, Symbol Not Found, out of memory, ...).
#
# Meant to run inside ghcr.io/matco/connectiq-tester, which ships the Connect IQ SDK,
# Garmin's official device files and fonts, the simulator and Xvfb.
# Usage: run-simulator-tests.sh [device-id] [face]
#   device-id  default fr55, the Forerunner 55
#   face       a folder in faces/ (one store app each), default flux
# Results (logs + screenshot) are written to bin/sim-results/ in the repository, or to
# $SIM_OUT_DIR when set (CI tests every face on a watch in one container, one folder each).

set -uo pipefail

DEVICE_ID=${1:-fr55}
FACE=${2:-flux}
SMOKE_SECONDS=${SMOKE_SECONDS:-20}
REPO_DIR=$(pwd)
OUT_DIR=$(realpath -m "${SIM_OUT_DIR:-$REPO_DIR/bin/sim-results}")
WORK_DIR=/tmp/flux-sim
FACE_DIR="faces/$FACE"
JUNGLE="$FACE_DIR/monkey.jungle"
MANIFEST="$FACE_DIR/manifest.xml"
ERROR_PATTERN='Error:|Unhandled Exception|Symbol Not Found|Out Of Memory|Stack:|Failed invoking|IQ!'

# The SDK and simulator look for devices/fonts under ~/.Garmin; the image installs them for root.
export HOME=/root

mkdir -p "$OUT_DIR"
rm -rf "$WORK_DIR" && cp -r "$REPO_DIR" "$WORK_DIR" && cd "$WORK_DIR" || exit 1

[[ -f "$JUNGLE" ]] || { echo "ERROR: no face '$FACE' ($JUNGLE missing)"; exit 1; }

echo "== Environment (face: $FACE)"
monkeyc --version || true
if [[ ! -d "$HOME/.Garmin/ConnectIQ/Devices/$DEVICE_ID" ]]; then
    echo "ERROR: device '$DEVICE_ID' is not in the image. Devices available:"
    ls "$HOME/.Garmin/ConnectIQ/Devices/"
    exit 1
fi
grep -o '"connectIQVersion": *"[^"]*"' "$HOME/.Garmin/ConnectIQ/Devices/$DEVICE_ID/compiler.json" \
    | sort -u | sed "s/^/$DEVICE_ID /"

# Build this copy for the device under test only, which keeps the compile fast.
sed -i '/<iq:product /d' "$MANIFEST"
sed -i "s|<iq:products>|<iq:products>\n            <iq:product id=\"$DEVICE_ID\"/>|" "$MANIFEST"

openssl genrsa -out /tmp/key.pem 4096 2>/dev/null
openssl pkcs8 -topk8 -inform PEM -outform DER -in /tmp/key.pem -out /tmp/key.der -nocrypt

echo "== Compile (unit tests)"
mkdir -p bin
if ! monkeyc -f "$JUNGLE" -d "$DEVICE_ID" -o bin/test.prg -y /tmp/key.der -t 2>&1 \
        | tee "$OUT_DIR/compile-test.log"; then
    echo "ERROR: test build failed"; exit 1
fi
[[ -f bin/test.prg ]] || { echo "ERROR: test build produced no .prg"; exit 1; }

echo "== Compile (app)"
if ! monkeyc -f "$JUNGLE" -d "$DEVICE_ID" -o bin/app.prg -y /tmp/key.der 2>&1 \
        | tee "$OUT_DIR/compile-app.log"; then
    echo "ERROR: app build failed"; exit 1
fi
[[ -f bin/app.prg ]] || { echo "ERROR: app build produced no .prg"; exit 1; }

echo "== Start simulator"
export DISPLAY=:99
# A previous run in this container (another face) may have left its simulator or display.
pkill -x simulator 2>/dev/null; pkill -x Xvfb 2>/dev/null; sleep 1
rm -f /tmp/.X99-lock /tmp/.X11-unix/X99
Xvfb "$DISPLAY" -screen 0 1280x1024x24 >/dev/null 2>&1 &
XVFB_PID=$!
sleep 2
simulator >"$OUT_DIR/simulator.log" 2>&1 &
SIM_PID=$!
trap 'kill $SIM_PID $XVFB_PID 2>/dev/null' EXIT
sleep 8

status=0

echo "== Unit tests on $DEVICE_ID"
# monkeydo exits non-zero even when tests pass, so judge by its output instead.
timeout 180 monkeydo bin/test.prg "$DEVICE_ID" -t >"$OUT_DIR/unit-tests.log" 2>&1
cat "$OUT_DIR/unit-tests.log"
if [[ $(grep -E '^(PASSED|FAILED|ERROR)' "$OUT_DIR/unit-tests.log" | tail -1) == PASSED* ]]; then
    echo "Unit tests: PASSED"
    unit_result="PASSED"
else
    unit_result="FAILED"
    echo "ERROR: unit tests did not pass on $DEVICE_ID"
    status=1
fi

echo "== Smoke test: run the watch face for ${SMOKE_SECONDS}s on $DEVICE_ID"
monkeydo bin/app.prg "$DEVICE_ID" >"$OUT_DIR/smoke.log" 2>&1 &
MONKEYDO_PID=$!
sleep "$SMOKE_SECONDS"
# Capture the screen while the watch face is still running, after it has drawn. Big
# screens can take longer to show the face, so retake a blank (single-colour) capture.
capture_screen() {
    xwd -root -silent -display "$DISPLAY" >/tmp/screen.xwd 2>/dev/null || return 1
    convert xwd:/tmp/screen.xwd -trim +repage "$OUT_DIR/simulator-screen.png" || return 1
}
if command -v xwd >/dev/null && command -v convert >/dev/null; then
    for attempt in 1 2 3 4; do
        capture_screen || break
        spread=$(convert "$OUT_DIR/simulator-screen.png" -format '%[fx:standard_deviation]' info:)
        echo "Screenshot attempt $attempt: colour spread $spread"
        awk -v s="$spread" 'BEGIN { exit !(s > 0.05) }' && break
        sleep 10
    done
    # Put the target look (docs/reference) next to the simulator for review.
    ref="$REPO_DIR/docs/reference/$FACE-fr55-expected-ui.jpg"
    [[ "$FACE" == flux ]] && ref="$REPO_DIR/docs/reference/fr55-expected-ui.jpg"
    if [[ "$DEVICE_ID" == fr55 && -f "$ref" && -f "$OUT_DIR/simulator-screen.png" ]]; then
        convert \( "$ref" -resize x440 -bordercolor white -border 6x0 \) \
            \( "$OUT_DIR/simulator-screen.png" -resize x440 \) +append \
            "$OUT_DIR/simulator-comparison.png" || true
    fi
fi
if kill -0 "$MONKEYDO_PID" 2>/dev/null; then
    smoke_exit=124
    kill "$MONKEYDO_PID" 2>/dev/null
    wait "$MONKEYDO_PID" 2>/dev/null
else
    wait "$MONKEYDO_PID"
    smoke_exit=$?
fi
cat "$OUT_DIR/smoke.log"
if grep -Eq "$ERROR_PATTERN" "$OUT_DIR/smoke.log"; then
    echo "ERROR: the watch face reported a runtime error in the simulator (see above)"
    status=1
elif [[ $smoke_exit -ne 124 ]]; then
    # 124 = still running when the timeout hit, which is what a healthy watch face does.
    echo "ERROR: monkeydo exited early with code $smoke_exit; the watch face did not keep running"
    status=1
else
    echo "Smoke test: PASSED (no runtime errors in ${SMOKE_SECONDS}s)"
fi
{
    echo "- Face: $FACE"
    echo "- Device: $DEVICE_ID"
    echo "- Unit tests: $unit_result ($(grep -E '^(PASSED|FAILED)' "$OUT_DIR/unit-tests.log" | tail -1))"
    grep -q . "$OUT_DIR/smoke.log" && grep -Eq "$ERROR_PATTERN" "$OUT_DIR/smoke.log" \
        && echo "- Smoke test: FAILED (runtime error, see smoke.log)" \
        || echo "- Smoke test: exit $smoke_exit (124 = still running after ${SMOKE_SECONDS}s, OK)"
} >"$OUT_DIR/summary.md"

exit $status
