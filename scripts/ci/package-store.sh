#!/bin/bash
# Build the Connect IQ store package (.iq) and a matching sideload file (.prg).
# Runs inside ghcr.io/matco/connectiq-tester, which has Garmin's official device files
# for every watch in manifest.xml (see supported-devices.json).
#
# Usage: package-store.sh <signing-key.der> <out-dir> [version]
# Writes <out-dir>/flux[-<version>].iq, <out-dir>/flux-beta[-<version>].iq and
# <out-dir>/flux-fr55[-<version>].prg.
#
# The beta .iq is the same app under its own fixed app id, so it can be uploaded to the
# store as a separate "Beta app" entry while the public entry is waiting for review.
# FREE CONSTRAINT: Connect IQ SDK, store uploads and this container image are free.
set -euo pipefail

KEY=$(realpath "$1")
OUT_DIR=$(realpath -m "$2")
VERSION=${3:-}
SUFFIX=${VERSION:+-$VERSION}
DEVICE_ID=fr55
BETA_APP_ID=47c28132-d1fe-4ac6-a842-9696c3a7fec5   # never change: beta store updates must keep this id
REPO_DIR=$(pwd)
WORK_DIR=/tmp/flux-store

export HOME=/root   # the image installs the SDK devices for root

mkdir -p "$OUT_DIR"
rm -rf "$WORK_DIR" && cp -r "$REPO_DIR" "$WORK_DIR" && cd "$WORK_DIR"

# Store manifest: every supported watch, and the release version if given.
if [[ -n "$VERSION" ]]; then
    # Only the application's own version line, not <iq:manifest version="3">.
    sed -i -E "s/^([[:space:]]*)version=\"[0-9.]+\"/\1version=\"$VERSION\"/" manifest.xml
fi
grep -E '^[[:space:]]*version=' manifest.xml
echo "Devices: $(grep -c '<iq:product id=' manifest.xml)"

monkeyc --version
monkeyc --package-app --release -f monkey.jungle -y "$KEY" -o "$OUT_DIR/flux$SUFFIX.iq"
monkeyc --release -f monkey.jungle -d "$DEVICE_ID" -y "$KEY" -o "$OUT_DIR/flux-fr55$SUFFIX.prg"

# Beta package: same build under the beta app id.
sed -i -E "0,/^([[:space:]]*)id=\"[0-9a-f-]+\"/s//\1id=\"$BETA_APP_ID\"/" manifest.xml
grep -E '^[[:space:]]*id=' manifest.xml
monkeyc --package-app --release -f monkey.jungle -y "$KEY" -o "$OUT_DIR/flux-beta$SUFFIX.iq"
ls -la "$OUT_DIR"
