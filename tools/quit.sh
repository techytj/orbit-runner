#!/usr/bin/env bash
# Close the game at four moments while it is still loading; each time it must close, and without crashing.
#   tools/quit.sh              the project as it is
#   tools/quit.sh PATH         a built game, e.g. dist/stage/linux/orbit-runner. Test this one before a release:
#                              it has crashed on closing where the project did not.
# Uses its own save folders, and runs two at a time because each copy needs about 3 GB.
set -uo pipefail
cd "$(dirname "$0")/.."
if [ $# -gt 0 ]; then game=("$(realpath "$1")"); else game=(.tools/godot/godot --path .); fi
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
# run FOLDER FRAME SECONDS: the game's own exit code, which gamescope would hide
run() {
  XDG_DATA_HOME="$out/$1" timeout -k 2 "$3" gamescope --backend headless -W 1280 -H 720 -- \
    bash -c 'code=$1; shift; "$@"; echo $? >"$code"' _ "$out/$1.code" "${game[@]}" --audio-driver Dummy --quit-after "$2" >"$out/$1.log" 2>&1
  [ "$(cat "$out/$1.code" 2>/dev/null)" = 0 ]
}
mkdir "$out/first"
run first 900 110 || { echo "FAIL the first start did not finish"; exit 1; }      # prepares the shaders, which is slow
one() {
  cp -r "$out/first" "$out/$1"
  if run "$1" "$1" 25; then echo "PASS closed at frame $1"
  else echo "FAIL at frame $1: exit code $(cat "$out/$1.code" 2>/dev/null || echo "none, it never closed")"; touch "$out/bad"; fi
}
one 5 & one 20 & wait
one 40 & one 60 & wait
[ ! -e "$out/bad" ]
