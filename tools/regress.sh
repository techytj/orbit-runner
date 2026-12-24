#!/usr/bin/env bash
# Every check, run side by side. Use before each commit.
set -uo pipefail
cd "$(dirname "$0")/.."
G=.tools/godot/godot
# keep real controllers out: someone playing while this runs must not steer the tests
QUIET=(nice -n 15); command -v bwrap >/dev/null && QUIET+=(bwrap --dev-bind / / --tmpfs /dev/input --die-with-parent)
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
$G --headless --path . --import >"$out/import" 2>&1
grep -E 'SCRIPT ERROR|Parse Error' "$out/import" && { echo "scripts do not load"; exit 1; }
for t in tests/test_*.gd; do
  ( timeout 60 "${QUIET[@]}" $G --headless --path . -s "$t" >"$out/$(basename "$t")" 2>&1; echo "exit $?" >>"$out/$(basename "$t")" ) &
done
wait
bad=0
for f in "$out"/test_*; do
  echo "== $(basename "$f" .gd)"; grep -E '^(PASS|FAIL)|SCRIPT ERROR|Parse Error' "$f"
  if ! grep -q '^ALL PASS' "$f" || ! grep -q '^exit 0' "$f" || grep -q 'SCRIPT ERROR' "$f"; then bad=1; echo "   ^ FAILED"; fi
done
[ $bad = 0 ] && echo "EVERYTHING PASSED" || echo "SOMETHING FAILED"
exit $bad
