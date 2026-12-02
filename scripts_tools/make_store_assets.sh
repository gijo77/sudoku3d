#!/usr/bin/env bash
# Regenerates icons, the feature graphic and phone screenshots into store/ and assets/icons/.
# Needs Godot (auto-detected) and python3. Screenshots are rendered by Godot (no device needed).
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts_tools/_env.sh
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP:?}"' EXIT

python3 scripts_tools/make_icons.py
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

grab() {  # grab <out.png> <project dir> <resolution> <frame> <godot args...>
  local out="$1" proj="$2" res="$3" frame="$4"; shift 4
  "$GODOT" --path "$proj" --resolution "$res" --write-movie "$TMP/f.png" --fixed-fps 30 --quit-after $((frame + 2)) "$@" >/dev/null 2>&1
  cp "$TMP/f$(printf '%08d' "$frame").png" "$out"
  rm -f "$TMP"/f*.png "$TMP"/f.wav
}

# Neon Lattice store icon + feature graphic (replaces the icon_512 written by make_icons.py)
"$GODOT" --path . res://scripts_tools/store_art/render_store_art.tscn -- "$PWD/store" >/dev/null 2>&1
# Butter Pop phone screenshots: raw 1080x1920 renders, then captioned frames.
# The demo runs write to the game's user data, so it is backed up and restored.
UD="$HOME/Library/Application Support/Godot/app_userdata/Sudoku 3D"
mkdir -p "$TMP/raw" "$TMP/ud" store/screenshots
cp "$UD"/*.json "$TMP/ud/" 2>/dev/null || true
grab "$TMP/raw/menu.png" . 540x960 18 scenes/main_menu.tscn
grab "$TMP/raw/rewards.png" . 540x960 18 scenes/rewards.tscn
grab "$TMP/raw/game.png" . 540x960 38 scenes/game_3d.tscn -- --demo
grab "$TMP/raw/cube.png" . 540x960 38 scenes/game_3d.tscn -- --demo --cube
grab "$TMP/raw/dark.png" . 540x960 38 scenes/game_3d.tscn -- --demo --dark
grab "$TMP/raw/win.png" . 540x960 88 scenes/game_3d.tscn -- --demo --win
cp "$TMP/ud/"*.json "$UD/" 2>/dev/null || true
"$GODOT" --path . res://scripts_tools/store_art/render_screenshots.tscn -- "$TMP/raw" "$PWD/store/screenshots" </dev/null >/dev/null 2>&1
echo "Store assets written to store/"
