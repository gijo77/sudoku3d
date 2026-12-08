#!/usr/bin/env bash
# Records the Play Store promo video to build/promo_sudoku3d.avi (MJPEG, 1080 x 1920, 30 fps).
# Upload it to YouTube (unlisted is fine) and paste the link in Play Console > Main store listing > Video.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts_tools/_env.sh
mkdir -p build
UD="$HOME/Library/Application Support/Godot/app_userdata/Sudoku 3D"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP:?}"' EXIT
cp "$UD"/*.json "$UD"/settings.cfg "$TMP/" 2>/dev/null || true   # the demo games write save data
"$GODOT" --path . --resolution 540x960 --write-movie build/promo_sudoku3d.avi --fixed-fps 30 \
  res://scripts_tools/store_art/promo.tscn -- --promo </dev/null >/dev/null 2>&1 || true
rm -f "$UD"/*.json "$UD"/settings.cfg
cp "$TMP"/* "$UD/" 2>/dev/null || true
ls -lh build/promo_sudoku3d.avi
