#!/usr/bin/env bash
# Start the game full screen (F11 switches to a window).
cd "$(dirname "$0")"
exec .tools/godot/godot --path . --fullscreen "$@"
