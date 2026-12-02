#!/usr/bin/env bash
# Headless GUT run. GUT exits 0 and skips scripts that fail to parse, so scan
# the output as well: a script error or ignored test file must fail the run.
# Exit 2: no Godot binary found (TOOL MISSING line).
set -uo pipefail

cd "$(dirname "$0")/.."
export GODOT_MCP_RUNTIME=0 # keep the Godot MCP Toolkit runtime autoload off in headless runs
# Find Godot as scripts/gates.sh does: $GODOT, then godot on PATH, then /Applications/Godot*.app.
. scripts/gate_lib.sh
GODOT="$(find_godot)"
if [ -z "$GODOT" ]; then
	echo "TOOL MISSING: godot (install Godot 4.7.2 and set GODOT)" >&2
	exit 2
fi
export GODOT

# Import bundled assets (fonts) and refresh the global class cache before running GUT.
"$GODOT" --headless --import >/dev/null 2>&1 || true

out="$("$GODOT" --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit 2>&1)"
status=$?
printf '%s\n' "$out"

if [ "$status" -ne 0 ]; then
	echo "FAIL: godot exited with $status" >&2
	exit "$status"
fi
if grep -qE "SCRIPT ERROR|Parse Error|Ignoring script|[0-9]+ failing tests" <<< "$out"; then
	echo "FAIL: script errors, ignored scripts, or failing tests detected" >&2
	exit 1
fi
if ! grep -q "All tests passed" <<< "$out"; then
	echo "FAIL: GUT did not report 'All tests passed'" >&2
	exit 1
fi
