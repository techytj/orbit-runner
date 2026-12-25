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
# the long ones go in parts; between them the parts cover every level
jobs=()
for t in tests/test_*.gd; do
  n=$(basename "$t" .gd)
  case $n in
    test_rewind) for k in 0 1 2 3 4; do jobs+=("$n.$k $t $k 5"); done ;;
    test_bosses) for k in 6 14 22 30 38; do jobs+=("$n.$k $t $k"); done ;;
    test_bounds) for k in 0 1 2; do jobs+=("$n.$k $t $k 3"); done ;;
    *) jobs+=("$n $t") ;;
  esac
done
one() { local n=$1 t=$2; shift 2; timeout 100 "${QUIET[@]}" $G --headless --path . -s "$t" -- "$@" >"$out/$n" 2>&1; echo "exit $?" >>"$out/$n"; }
export -f one; export out G; printf '%s\n' "${jobs[@]}" | xargs -P 14 -L1 bash -c 'QUIET=('"${QUIET[*]}"'); one "$@"' _
[ "$(ls "$out"/test_* | wc -l)" = ${#jobs[@]} ] || { echo "SOMETHING FAILED: a test did not start"; exit 1; }
bad=0
for f in "$out"/test_*; do
  echo "== $(basename "$f")"; grep -E '^(PASS|FAIL)|SCRIPT ERROR|Parse Error' "$f"
  if ! grep -q '^ALL PASS' "$f" || ! grep -q '^exit 0' "$f" || grep -qE 'SCRIPT ERROR|ERROR: .*(not found|required|finite)' "$f"; then bad=1; echo "   ^ FAILED"; fi
done
[ $bad = 0 ] && echo "EVERYTHING PASSED" || echo "SOMETHING FAILED"
exit $bad
