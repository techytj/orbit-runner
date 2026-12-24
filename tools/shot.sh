#!/usr/bin/env bash
# Take a picture of the game without a window: tools/shot.sh OUT.png SECONDS [WIDTH HEIGHT]
# Extra options after the size go to the game, e.g. --close or --pose=glide
# (or pass "bench" as OUT to print frame times for the first SECONDS of the course)
set -euo pipefail
cd "$(dirname "$0")/.."
W=${3:-1920} H=${4:-1080}
if [ "$1" = bench ]; then ARG="--bench=$2"; else ARG="--shot=$(realpath -m "$1"),$2"; fi
timeout 180 gamescope --backend headless -W "$W" -H "$H" -w "$W" -h "$H" -- env -u WAYLAND_DISPLAY \
  .tools/godot/godot --path . --display-driver x11 --audio-driver Dummy --resolution "${W}x$H" -- "$ARG" "${@:5}" 2>&1 \
  | grep -v 'Gamescope WSI' | grep -E 'ERROR|SCRIPT|BENCH|at: ' || true
