#!/usr/bin/env bash
# Start the game full screen (F11 switches to a window).
cd "$(dirname "$0")"
# the scanned rocks and plants are not in git; fetch any that are missing
[ -d art/scans/monastery_stone_floor ] || { python3 tools/fetch_assets.py && .tools/godot/godot --headless --path . --import; }
exec .tools/godot/godot --path . --fullscreen "$@"
