#!/usr/bin/env bash
# Headless GUT run. GUT exits 0 and skips scripts that fail to parse, so scan
# the output as well: a script error or ignored test file must fail the run.
set -uo pipefail

cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

# Import bundled assets (fonts) and refresh the global class cache before running GUT.
"$GODOT" --headless --import >/dev/null 2>&1 || true

out="$("$GODOT" --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit 2>&1)"
status=$?
printf '%s\n' "$out"

if [ "$status" -ne 0 ]; then
	echo "FAIL: godot exited with $status" >&2
	exit "$status"
fi
if printf '%s\n' "$out" | grep -qE "SCRIPT ERROR|Parse Error|Ignoring script|[0-9]+ failing tests"; then
	echo "FAIL: script errors, ignored scripts, or failing tests detected" >&2
	exit 1
fi
if ! printf '%s\n' "$out" | grep -q "All tests passed"; then
	echo "FAIL: GUT did not report 'All tests passed'" >&2
	exit 1
fi
