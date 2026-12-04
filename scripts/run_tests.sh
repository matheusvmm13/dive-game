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
# M0 allowlist (owner reply of 2026-12-02: "accept the 19 known failures. Mark those tests as skipped."):
# commit 8b70347 deleted the player sprites that src/ui/components/PlayColumn.gd preloads. The 7 script
# errors below (with the file named on their "at:" line) and exactly 19 pending tests that say
# "M0 known failure" are accepted. Anything else still fails. Milestone M1 removes this block.
known_pending=19
filtered="$(awk '
	/^SCRIPT ERROR: / {
		err = $0
		if (getline at_line <= 0) { print err; exit }
		known = (err ~ /^SCRIPT ERROR: Parse Error: Preload file "res:\/\/assets\/sprites\/diving\/PNG\/player\/player-(idle|swiming)\.png" does not exist\.$/ \
			|| err ~ /^SCRIPT ERROR: Parse Error: Cannot infer the type of "TEX_DIVER_(IDLE|SWIM)" constant because the value doesn.t have a set type\.$/ \
			|| err ~ /^SCRIPT ERROR: Parse Error: The variable type is being inferred from a Variant value, so it will be typed as Variant\. \(Warning treated as error\.\)$/ \
			|| err ~ /^SCRIPT ERROR: Compile Error: Failed to compile depended scripts\.$/)
		where = (at_line ~ /at: GDScript::reload \(res:\/\/(src\/ui\/tutorial\/(PlayColumn|TutorialLesson1)\.gd|tests\/unit\/ui\/test_(level_authoring|play_column_tiles|tutorial_lesson1_scene)\.gd):[0-9]+\)$/)
		if (!(known && where)) { print err; print at_line }
		next
	}
	{ print }
' <<< "$out")"
if grep -qE "SCRIPT ERROR|Parse Error|Ignoring script|[0-9]+ failing tests" <<< "$filtered"; then
	echo "FAIL: script errors, ignored scripts, or failing tests detected" >&2
	exit 1
fi
if grep -q "All tests passed" <<< "$out"; then
	exit 0
fi
pending_total="$(grep -E '^Risky/Pending +[0-9]+$' <<< "$out" | awk '{print $2}')"
unknown_pending="$(grep '\[Pending\]' <<< "$out" | grep -vc 'M0 known failure')"
if [ "$pending_total" = "$known_pending" ] && [ "$unknown_pending" = "0" ] && ! grep -q "Failing Tests" <<< "$out"; then
	echo "NOTE: $known_pending known pending tests accepted (M0 ruling, removed in M1)"
	exit 0
fi
echo "FAIL: GUT did not report 'All tests passed'" >&2
exit 1
