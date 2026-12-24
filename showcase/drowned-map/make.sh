#!/usr/bin/env bash
# Puts the game together. The kits are not copied into this folder: they come from proof/arcade/kit each time.
#   ./make.sh project <folder>     a Godot project one can open (a copy, it stands alone)
#   ./make.sh dev <folder>         the same with links, so that a change here is seen there at once
#   ./make.sh web <folder>         the web build and a zip of it, in a folder outside the repository
#   ./make.sh test [words]         all tests of the game, one after the other (words: only those with that in the name)
#   ./make.sh letters|paper|map|things|faces|title|rooms|sounds     makes the font, the papers, Odo's map, the chest and the boat, the faces of Remi and Mote, the name, the page of things of each room, the tunes and noises anew
# GODOT=<path> names the engine, 4.7 or later.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
godot=${GODOT:-$(command -v godot || echo /opt/godot/Godot_v4.7.2-stable_linux.x86_64)}
kits="action combo feel paint world tale rpg sound touch test look"
most=45                                    # MB that a player may have to load: servers send the build packed, the engine alone is 39 MB unpacked and 9 MB packed

outside() { mkdir -p "$1"; local d; d=$(cd "$1" && pwd); case "$d/" in "$repo"/*) echo "choose a folder outside the repository" >&2; exit 2;; esac; echo "$d"; }

put() {   # folder, copy or link
  mkdir -p "$1/kit"
  cp "$here/project/project.godot" "$here/project/export_presets.cfg" "$1/"
  for k in $kits; do
    rm -rf "${1:?}/kit/$k"
    if [ "$2" = link ]; then ln -s "$repo/proof/arcade/kit/$k" "$1/kit/$k"; else cp -r "$repo/proof/arcade/kit/$k" "$1/kit/$k"; fi
  done
  rm -rf "${1:?}/game"
  if [ "$2" = link ]; then ln -s "$here" "$1/game"; else mkdir "$1/game"; (cd "$here" && tar cf - --exclude=./shots --exclude=./project --exclude=./make.sh .) | tar xf - -C "$1/game"; fi
}

import() { (cd "$1" && "$godot" --headless --import 2>&1 | grep -E 'SCRIPT ERROR|Parse Error|SHADER ERROR' -A3 && exit 1; exit 0); }

case ${1:-} in
  project) d=$(outside "${2:?a folder}"); put "$d" copy; import "$d"; echo "open $d/project.godot";;
  dev) d=$(outside "${2:?a folder}"); put "$d" link; import "$d"; echo "open $d/project.godot";;
  web)
    d=$(outside "${2:?a folder}"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
    put "$work" copy; import "$work"
    rm -rf "$d/web"; mkdir -p "$d/web"
    (cd "$work" && "$godot" --headless --export-release Web "$d/web/index.html") >"$work/log" 2>&1 || true
    if grep -E 'SCRIPT ERROR|Parse Error|^ERROR' "$work/log" || [ ! -s "$d/web/index.pck" ]; then echo "the web build failed"; tail -20 "$work/log"; exit 1; fi
    rm -f "$d/drowned-map-web.zip"; (cd "$d/web" && zip -qr9 ../drowned-map-web.zip .)
    mb=$(du -sb "$d/web" | awk '{printf "%.1f", $1/1e6}'); zipped=$(stat -c %s "$d/drowned-map-web.zip" | awk '{printf "%.1f", $1/1e6}')
    echo "web: $mb MB, zipped $zipped MB, the game's own pack $(stat -c %s "$d/web/index.pck" | awk '{printf "%.1f", $1/1e6}') MB"
    awk -v a="$zipped" -v b="$most" 'BEGIN { exit a > b }' || { echo "that is more than $most MB"; exit 1; };;
  test)
    shift; work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; put "$work" link; import "$work"; bad=0
    for t in "$here"/tests/test_*.gd; do
      n=$(basename "$t")
      if [ $# -gt 0 ]; then hit=0; for w in "$@"; do [[ $n == *$w* ]] && hit=1; done; [ $hit = 1 ] || continue; fi
      (cd "$work" && timeout "${LIMIT:-600}" "$godot" --headless --fixed-fps 60 -s "res://game/tests/$n") >"$work/log" 2>&1 || true
      if grep -q '^RESULT: PASS' "$work/log" && ! grep -qE '^FAIL:|SCRIPT ERROR|Parse Error|^ERROR' "$work/log"; then echo "ok   $n  $(grep -c '^PASS:' "$work/log") checks"
      else bad=1; echo "FAIL $n"; grep -E '^FAIL:|SCRIPT ERROR|Parse Error|^ERROR|^RESULT' -A2 "$work/log" | head -30; fi
    done; exit $bad;;
  letters) python3 "$here/tools/make_letters.py";;
  paper) python3 "$here/tools/make_paper.py";;
  map) python3 "$here/tools/make_map.py";;
  things) python3 "$here/tools/make_things.py";;
  rooms) python3 "$here/tools/room_sheets.py";;
  title) python3 "$here/tools/make_title.py";;
  faces)                                    # his own figure sits for them, so it needs a screen
    work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; put "$work" link; import "$work"
    (cd "$work" && ${DISPLAY:+env} $([ -n "${DISPLAY:-}" ] || echo "xvfb-run -a") "$godot" --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s res://game/tools/make_faces.gd);;
  sounds)
    work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; put "$work" link; import "$work"
    (cd "$work" && "$godot" --headless --audio-driver Dummy -s res://game/tools/make_sounds.gd -- "${@:2}");;
  *) sed -n 2,9p "$0"; exit 2;;
esac
