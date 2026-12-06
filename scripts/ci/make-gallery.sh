#!/bin/bash
# Purpose: Combine the simulator screenshots of every tested watch into one labelled image.
#
# Usage: make-gallery.sh <artifacts-dir> <supported-devices.json> <out.png> [prefix] [face]
# <artifacts-dir> holds one <prefix><device-id>/ folder per watch (CI artifacts); prefix
# defaults to simulator-results-. With a face, the screenshot is in its <face>/ subfolder
# (CI tests every face on a watch in one job: simulator-results-<device-id>/<face>/).
# Each tile is scaled to the same height and labelled "<name> <width>x<height> <shape>".
set -euo pipefail

IN_DIR=$1
DEVICES_JSON=$2
OUT=$3
PREFIX=${4:-simulator-results-}
FACE_SUBDIR=${5:+$5/}
TILE_HEIGHT=300
FONT=DejaVu-Sans   # from fonts-dejavu-core; ImageMagick's default font isn't installed
WORK=$(mktemp -d)

tiles=()
while IFS=$'\t' read -r id label; do
    shot="$IN_DIR/$PREFIX$id/${FACE_SUBDIR}simulator-screen.png"
    tile="$WORK/$id.png"
    if [[ -f "$shot" ]]; then
        convert "$shot" -resize "x$TILE_HEIGHT" -background black -gravity center \
            -extent "$((TILE_HEIGHT + 40))x$TILE_HEIGHT" "$tile"
    else
        convert -size "$((TILE_HEIGHT + 40))x$TILE_HEIGHT" xc:gray20 -fill white \
            -font "$FONT" -gravity center -pointsize 20 -annotate 0 "no screenshot" "$tile"
    fi
    convert "$tile" -background white -fill black -font "$FONT" -pointsize 16 \
        label:"$label" -gravity center -append "$tile"
    tiles+=("$tile")
done < <(python3 - "$DEVICES_JSON" <<'PY'
import json, re, sys
for d in json.load(open(sys.argv[1], encoding="utf-8"))["devices"]:
    if d.get("simulatorTest"):
        name = re.sub(r"[®™]", "", d["name"].split(" / ")[0]).strip()
        print("{}\t{} {}x{} {}".format(d["id"], name, d["width"], d["height"], d["shape"]))
PY
)

montage "${tiles[@]}" -tile 4x -geometry +6+6 -background white "$OUT"
echo "Gallery: $OUT (${#tiles[@]} watches)"
