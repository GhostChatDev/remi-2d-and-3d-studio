#!/bin/bash
# The game as a page for the browser:  build.sh <new empty folder>       about two minutes; its pictures need xvfb-run and python3 with Pillow
# FILM=<folder with film.mp4 and film.webp> build.sh ...                 the film of the fights plays while it loads
# What lies in <folder>/page afterwards is all of it: no file over 32 MB, 47 MB together.
set -e; HERE=$(cd "$(dirname "$0")" && pwd); GAME=$(cd "$HERE/../.." && pwd); ROOT=$(cd "$GAME/../.." && pwd); T=$1
mkdir -p "$T/project" "$T/web" "$T/page" "$T/pictures"; P="$T/page"
"$GAME/make.sh" project "$T/project" > /dev/null
sed -i "0,/custom_template\/release=\"\"/s##custom_template/release=\"$ROOT/tools/web/web_3d.zip\"#" "$T/project/export_presets.cfg"
(cd "$T/project"; godot --headless --export-release Web "$T/web/index.html" > "$T/log" 2>&1 || true); if grep -E "SCRIPT ERROR|Parse Error" "$T/log"; then exit 1; fi
cp "$HERE/pictures.gd" "$T/project/"
(cd "$T/project"; xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s res://pictures.gd -- "$T/pictures" > "$T/log_pictures" 2>&1)
python3 "$HERE/sheets.py" "$T/pictures" "$P" "$GAME/ui/title.webp"; cp "$GAME/ui/remi_hand.ttf" "$P/hand.ttf"
cd "$T/web"; W=$(stat -c %s index.wasm); K=$(stat -c %s index.pck); H=$(((K+1)/2)); [ $H -lt 32000000 ] || { echo "the game is too big for two parts"; exit 1; }
cp index.js index.audio.worklet.js index.audio.position.worklet.js "$P/"; gzip -9 -n -c index.wasm > "$P/index_z.wasm"; Z=$(stat -c %s "$P/index_z.wasm")
split -b $H -d -a 1 index.pck "$P/game_"; mv "$P/game_0" "$P/game_0.wasm"; mv "$P/game_1" "$P/game_1.wasm"
sed "s/\['index_z.wasm', [0-9]*\]/['index_z.wasm', $Z]/; s/\['game_0.wasm', [0-9]*\]/['game_0.wasm', $H]/; s/\['game_1.wasm', [0-9]*\]/['game_1.wasm', $((K-H))]/; s/'index.pck': [0-9]*, 'index.wasm': [0-9]*/'index.pck': $K, 'index.wasm': $W/" "$HERE/index.html" > "$P/index.html"
# the film of the fights (film.gd, film.py): made apart, it takes a while to record. Without it the painting is shown while it loads.
if [ -n "${FILM:-}" ]; then cp "$FILM/film.mp4" "$FILM/film.webp" "$P/"; fi
du -sb "$P"
