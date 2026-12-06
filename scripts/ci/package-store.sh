#!/bin/bash
# Build the Connect IQ store package (.iq) and a matching sideload file (.prg) for every
# face in faces/ — each face is its own store app (own manifest and app id).
# Runs inside ghcr.io/matco/connectiq-tester, which has Garmin's official device files
# for every watch in the manifests (see supported-devices.json).
#
# Usage: package-store.sh <signing-key.der> <out-dir> [version] [face...]
# Writes, per face: <out-dir>/<face>[-<version>].iq and <out-dir>/<face>-fr55[-<version>].prg,
# and <out-dir>/<face>-beta[-<version>].iq when faces/<face>/beta-app-id.txt exists.
# With no faces given, every folder in faces/ with a monkey.jungle is packaged.
# PACKAGE_PARTS (environment, default "store beta") picks what to build: "store" = the
# .iq + FR55 .prg, "beta" = the beta .iq. Each part compiles the face for every watch
# (~3 min), so CI builds every part of every face in its own parallel job.
#
# The beta .iq is the same app under its own fixed app id, so it can be uploaded to the
# store as a separate "Beta app" entry while the public entry is waiting for review.
# FREE CONSTRAINT: Connect IQ SDK, store uploads and this container image are free.
set -euo pipefail

KEY=$(realpath "$1")
OUT_DIR=$(realpath -m "$2")
VERSION=${3:-}
shift $(( $# < 3 ? $# : 3 ))
SUFFIX=${VERSION:+-$VERSION}
PARTS=" ${PACKAGE_PARTS:-store beta} "
DEVICE_ID=fr55
REPO_DIR=$(pwd)
WORK_DIR=/tmp/flux-store

export HOME=/root   # the image installs the SDK devices for root

FACES=("$@")
if [[ ${#FACES[@]} -eq 0 ]]; then
    for jungle in faces/*/monkey.jungle; do FACES+=("$(basename "$(dirname "$jungle")")"); done
fi

mkdir -p "$OUT_DIR"
rm -rf "$WORK_DIR" && cp -r "$REPO_DIR" "$WORK_DIR" && cd "$WORK_DIR"
monkeyc --version

for FACE in "${FACES[@]}"; do
    JUNGLE="faces/$FACE/monkey.jungle"
    MANIFEST="faces/$FACE/manifest.xml"
    echo "== $FACE"
    # Store manifest: every supported watch, and the release version if given.
    if [[ -n "$VERSION" ]]; then
        # Only the application's own version line, not <iq:manifest version="3">.
        sed -i -E "s/^([[:space:]]*)version=\"[0-9.]+\"/\1version=\"$VERSION\"/" "$MANIFEST"
    fi
    grep -E '^[[:space:]]*version=' "$MANIFEST"
    echo "Devices: $(grep -c '<iq:product id=' "$MANIFEST")"

    if [[ "$PARTS" == *" store "* ]]; then
        monkeyc --package-app --release -f "$JUNGLE" -y "$KEY" -o "$OUT_DIR/$FACE$SUFFIX.iq"
        monkeyc --release -f "$JUNGLE" -d "$DEVICE_ID" -y "$KEY" \
            -o "$OUT_DIR/$FACE-fr55$SUFFIX.prg"
    fi

    # Beta package: same build under the face's fixed beta app id (never change it:
    # beta store updates must keep this id).
    if [[ "$PARTS" == *" beta "* && -f "faces/$FACE/beta-app-id.txt" ]]; then
        BETA_APP_ID=$(tr -d '[:space:]' < "faces/$FACE/beta-app-id.txt")
        sed -i -E "0,/^([[:space:]]*)id=\"[0-9a-f-]+\"/s//\1id=\"$BETA_APP_ID\"/" "$MANIFEST"
        grep -E '^[[:space:]]*id=' "$MANIFEST"
        monkeyc --package-app --release -f "$JUNGLE" -y "$KEY" \
            -o "$OUT_DIR/$FACE-beta$SUFFIX.iq"
    fi
done
ls -la "$OUT_DIR"
