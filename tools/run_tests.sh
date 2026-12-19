#!/usr/bin/env bash
# Run every headless Godot test script in tests/ and report per-script
# pass/fail counts. Exits non-zero if any script fails or times out.
#
# Usage:
#   GODOT_BIN=/path/to/godot tools/run_tests.sh
# GODOT_BIN defaults to `godot`/`godot4` on PATH. The project must already
# be imported (`godot --headless --path . --import`) or pass --import.
set -uo pipefail
cd "$(dirname "$0")/.."

GODOT_BIN="${GODOT_BIN:-$(command -v godot || command -v godot4 || true)}"
if [ -z "$GODOT_BIN" ]; then
  echo "error: set GODOT_BIN to the Godot 4.7.2 binary" >&2
  exit 2
fi
export GODOT_BIN

if [ "${1:-}" = "--import" ]; then
  echo "== importing project"
  timeout 2400 "$GODOT_BIN" --headless --path . --import > /tmp/zcorpse-import.log 2>&1
  echo "import exit=$?"
fi

fail=0
total_pass=0
total_fail=0
shopt -s nullglob
scripts=(tests/*_test.gd)
echo "== running ${#scripts[@]} test scripts with $GODOT_BIN"
for t in "${scripts[@]}"; do
  n="$(basename "$t" .gd)"
  log="/tmp/zcorpse-test-$n.log"
  timeout 300 "$GODOT_BIN" --headless --path . --script "res://$t" > "$log" 2>&1
  code=$?
  pass="$(grep -c '^PASS' "$log" || true)"
  failed="$(grep -c '^FAIL' "$log" || true)"
  total_pass=$((total_pass + pass))
  total_fail=$((total_fail + failed))
  echo "$n exit=$code pass=$pass fail=$failed"
  if [ "$code" -ne 0 ] || [ "$failed" -ne 0 ]; then
    fail=1
    grep '^FAIL' "$log" || true
    echo "--- tail of $log"
    tail -20 "$log"
  fi
done
echo "TOTAL scripts=${#scripts[@]} pass=$total_pass fail=$total_fail"
exit "$fail"
