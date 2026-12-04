#!/bin/bash
# Build the Connect IQ store package (.iq) and a matching sideload file (.prg).
# Runs inside ghcr.io/matco/connectiq-tester, which has Garmin's official device files;
# the store only accepts official product ids (fr55), not our hand-written "forerunner55".
#
# Usage: package-store.sh <signing-key.der> <out-dir> [version]
# Writes <out-dir>/flux[-<version>].iq and <out-dir>/flux-fr55[-<version>].prg.
# FREE CONSTRAINT: Connect IQ SDK, store uploads and this container image are free.
set -euo pipefail

KEY=$(realpath "$1")
OUT_DIR=$(realpath -m "$2")
VERSION=${3:-}
SUFFIX=${VERSION:+-$VERSION}
DEVICE_ID=fr55
REPO_DIR=$(pwd)
WORK_DIR=/tmp/flux-store

export HOME=/root   # the image installs the SDK devices for root

mkdir -p "$OUT_DIR"
rm -rf "$WORK_DIR" && cp -r "$REPO_DIR" "$WORK_DIR" && cd "$WORK_DIR"

# Store manifest: the official FR55 id only, and the release version if given.
sed -i '/<iq:product /d' manifest.xml
sed -i "s|<iq:products>|<iq:products>\n            <iq:product id=\"$DEVICE_ID\"/>|" manifest.xml
if [[ -n "$VERSION" ]]; then
    # Only the application's own version line, not <iq:manifest version="3">.
    sed -i -E "s/^([[:space:]]*)version=\"[0-9.]+\"/\1version=\"$VERSION\"/" manifest.xml
fi
grep -E '^[[:space:]]*version=|<iq:product id=' manifest.xml

# Drop qualifiers for the hand-written device id; monkeyc rejects unknown devices.
sed -i -E '/^forerunner55\./d' monkey.jungle

monkeyc --version
monkeyc --package-app --release -f monkey.jungle -y "$KEY" -o "$OUT_DIR/flux$SUFFIX.iq"
monkeyc --release -f monkey.jungle -d "$DEVICE_ID" -y "$KEY" -o "$OUT_DIR/flux-fr55$SUFFIX.prg"
ls -la "$OUT_DIR"
