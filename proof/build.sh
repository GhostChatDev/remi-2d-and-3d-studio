#!/usr/bin/env bash
# Makes the playable builds of the arcade.  proof/build.sh <folder outside the repository> [web windows macos linux]
# Needs the export templates of the same Godot version (editor: Manage Export Templates). Nothing is signed by a known maker.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
[ $# -ge 1 ] || { sed -n 2,3p "$0"; exit 2; }
mkdir -p "$1"; out=$(cd "$1" && pwd); shift
case "$out/" in "$(git -C "$here" rev-parse --show-toplevel)"/*) echo "choose a folder outside the repository"; exit 2;; esac
[ $# -gt 0 ] || set -- web windows macos linux
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
cd "$here/arcade"
godot --headless --import >"$work/log" 2>&1 || { cat "$work/log"; exit 1; }

make() {   # preset, file
  if ! godot --headless --export-release "$1" "$2" >"$work/log" 2>&1 || grep -E 'SCRIPT ERROR|Parse Error|^ERROR' "$work/log" || [ ! -s "$2" ]; then
    echo "FAILED: $1"; grep -v '%' "$work/log" | tail -20; exit 1
  fi
}
for kind in "$@"; do
  dir="$work/$kind/studio-arcade"; mkdir -p "$dir"; zip="$out/arcade-$kind.zip"; rm -f "$zip"
  case $kind in
    web) make Web "$dir/index.html"; sed 's/^@web //;/^@/d' "$here/build-notes.txt" >"$dir/README.txt";;
    windows) make Windows "$dir/studio-arcade.exe"; sed 's/^@windows //;/^@/d' "$here/build-notes.txt" >"$dir/README.txt";;
    linux) make Linux "$dir/studio-arcade.x86_64"; sed 's/^@linux //;/^@/d' "$here/build-notes.txt" >"$dir/README.txt";;
    macos) make macOS "$work/app.zip"; unzip -q "$work/app.zip" -d "$dir"; sed 's/^@macos //;/^@/d' "$here/build-notes.txt" >"$dir/README.txt";;
    *) echo "no such build: $kind"; exit 2;;
  esac
  (cd "$work/$kind" && zip -qr9y "$zip" studio-arcade)
  printf '%-8s %6.1f MB to download, %6.1f MB unpacked\n' "$kind" "$(stat -c %s "$zip" | awk '{print $1/1e6}')" "$(du -sb "$dir" | awk '{print $1/1e6}')"
done
