#!/usr/bin/env bash
# Tests for scripts/scope_guard.sh, scripts/arch_lint.sh, scripts/gate_lib.sh and the Godot lookup of
# scripts/run_tests.sh and scripts/export_web.sh (with a fake godot). Usage: bash scripts/test_guardrails.sh
# Runs in a temporary git repo (mktemp -d) that holds a copy of the scripts and docs. Offline, a few seconds.
# The real repo is not changed. The temporary folder is removed on exit.
# Exit 0: every case passed. Exit 1: a case failed (one FAIL line each).
# bash 3.2 compatible.
set -u
src_root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
repo="$tmp/repo"
pass_n=0
fail_n=0

ok() { pass_n=$((pass_n + 1)); }
bad() { echo "FAIL: $1"; fail_n=$((fail_n + 1)); }

# expect <name> <expected exit code> <required output text or ""> <command...>
expect() {
	name="$1"; want="$2"; text="$3"; shift 3
	out="$("$@" 2>&1)"; rc=$?
	if [ "$rc" -ne "$want" ]; then
		bad "$name: exit $rc, wanted $want. Output: $(echo "$out" | head -n 3 | tr '\n' ' ')"
	elif [ -n "$text" ] && ! echo "$out" | grep -qF -- "$text"; then
		bad "$name: output lacks '$text'. Output: $(echo "$out" | head -n 3 | tr '\n' ' ')"
	else
		ok
	fi
}

# --- Syntax -------------------------------------------------------------------------------
for f in scope_guard.sh arch_lint.sh gates.sh gate_lib.sh run_tests.sh export_web.sh check_docs.sh test_guardrails.sh; do
	expect "bash -n $f" 0 "" bash -n "$src_root/scripts/$f"
done

# --- The temporary repo ---------------------------------------------------------------------
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com
export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
mkdir -p "$repo/scripts" "$repo/docs"
cp "$src_root/scripts/scope_guard.sh" "$src_root/scripts/arch_lint.sh" "$src_root/scripts/gate_lib.sh" \
	"$src_root/scripts/run_tests.sh" "$src_root/scripts/export_web.sh" "$repo/scripts/"
cp "$src_root/docs/scope.txt" "$src_root/docs/ARCHITECTURE.md" "$src_root/docs/BUILD_NOTES.md" \
	"$src_root/docs/SPEC.md" "$src_root/docs/core-rules-mvp-constraints.md" "$repo/docs/"
cd "$repo" || exit 1
git init -q && git symbolic-ref HEAD refs/heads/main
git add -A && git commit -q -m base
G="bash scripts/scope_guard.sh"
A="bash scripts/arch_lint.sh"

reset() { git reset -q --hard; git clean -fdq; }
commit_all() { git add -A && git commit -q -m "$1"; }
put() { mkdir -p "$(dirname "$1")"; printf '%s\n' "$2" >"$1"; }
# add_row <M<N>> <table title> <row>: adds a row below the table header of that section
add_row() {
	awk -v ms="$1" -v tb="$2" -v row="$3" '
		/^## / { insec = ($2 == ms) }
		/^### / { intb = insec && ($0 == "### " tb); seps = 0 }
		{ print }
		intb && /^\| :---/ && !seps { print row; seps = 1 }
	' docs/BUILD_NOTES.md >"$tmp/notes.new" && cp "$tmp/notes.new" docs/BUILD_NOTES.md
}

# --- scope_guard ---------------------------------------------------------------------------
reset
put src/core/Foo.gd "extends RefCounted"
expect "scope: path in scope (M1)" 0 "PASS" $G M1
put src/ui/screens/X.gd "extends Control"
expect "scope: path outside scope (M1)" 1 "OUT OF SCOPE: src/ui/screens/X.gd" $G M1
reset
put src/core/Foo.gd.uid "uid://abc"
put docs/evidence/M1/tests.txt "ok"
echo "x" >>docs/BUILD_NOTES.md
expect "scope: .uid sidecar and shared docs are in scope" 0 "PASS" $G M1
reset
put docs/core-rules-mvp-constraints.md "changed"
expect "scope: locked rules file changed" 1 "LOCKED: docs/core-rules-mvp-constraints.md" $G M1
sed 's/^\[M1\]$/[M1]\ndocs\/**/' docs/scope.txt >"$tmp/s.txt" && cp "$tmp/s.txt" docs/scope.txt
expect "scope: locked rules file stays locked with docs/** in scope.txt" 1 "LOCKED:" $G M1
reset
put docs/.locked-rules.sha256 "0"
expect "scope: locked hash file changed" 1 "LOCKED: docs/.locked-rules.sha256" $G M1
reset
put src/ui/deep/x.gd "extends Control"
expect "scope: single star does not cross a slash (src/ui/*.gd)" 1 "OUT OF SCOPE" $G M1
reset
git checkout -q -b m1-test
put scripts/other.sh "echo hi"
commit_all "S1-01: out of scope, committed"
expect "scope: committed slice change is found (base: start of the milestone)" 1 "OUT OF SCOPE: scripts/other.sh" $G M1
expect "scope: explicit base ref" 0 "PASS" $G M1 HEAD
git checkout -q main && git branch -q -D m1-test && reset

# Chained branches: m1 starts from an unmerged m0 branch. The M0 paths must not count in M1.
git checkout -q -b m0-chain
put .mcp.json '{}'
put addons/godot_mcp_toolkit/plugin.cfg 'version="1"'
commit_all "S0-02: MCP toolkit install"
git checkout -q -b m1-chain
expect "scope: chained branch, no M1 commit yet" 0 "PASS" $G M1
put src/core/Foo.gd "extends RefCounted"
commit_all "S1-01: core change"
expect "scope: chained branch, M0 paths of the branch before do not count" 0 "PASS" $G M1
put scripts/other.sh "echo hi"
commit_all "S1-02: out of scope"
expect "scope: chained branch, an M1 slice out of scope still fails" 1 "OUT OF SCOPE: scripts/other.sh" $G M1
if $G M1 2>&1 | grep -qE 'mcp\.json|godot_mcp_toolkit'; then bad "scope: chained branch reports an M0 path"; else ok; fi
expect "scope: chained branch, explicit base ref overrides" 1 "OUT OF SCOPE: .mcp.json" $G M1 main
git checkout -q main && git branch -q -D m1-chain m0-chain && reset

# Fallback: every commit on HEAD is a slice commit (no start commit): merge-base, HEAD~1, HEAD logic.
git checkout -q --orphan s1-only
commit_all "S1-01: only slice commits"
expect "scope: no start commit, fallback base passes a clean tree" 0 "PASS" $G M1
git checkout -q -f main && git branch -q -D s1-only && reset

# Owner music files are local (git-ignored) and never counted.
put assets/audio/music/track.ogg "x"
put assets/audio/music/track.ogg.import "x"
expect "scope: assets/audio/music/ is skipped in every milestone" 0 "PASS" $G M0
reset

# SPEC rows: only the "Test or evidence" cell may change.
sed 's/^\(| REQ-LOOP-001 |[^|]*| \)NEW: /\1NEW (moved): /' docs/SPEC.md >"$tmp/spec" && cp "$tmp/spec" docs/SPEC.md
expect "scope: SPEC test cell change passes" 0 "PASS" $G M2
reset
sed 's/^\(| REQ-LOOP-001 |.*\)| new | M1 |$/\1| exists | M1 |/' docs/SPEC.md >"$tmp/spec" && cp "$tmp/spec" docs/SPEC.md
expect "scope: SPEC status change fails" 1 "SPEC ROW CHANGED: REQ-LOOP-001" $G M2
reset
sed 's/^\(| REQ-LOOP-001 |.*\)| new | M1 |$/\1| new | M2 |/' docs/SPEC.md >"$tmp/spec" && cp "$tmp/spec" docs/SPEC.md
expect "scope: SPEC milestone change fails" 1 "SPEC ROW CHANGED: REQ-LOOP-001" $G M2
reset
sed 's/^| REQ-LOOP-001 | A turn has five steps/| REQ-LOOP-001 | A turn has six steps/' docs/SPEC.md >"$tmp/spec" && cp "$tmp/spec" docs/SPEC.md
expect "scope: SPEC rule text change fails" 1 "SPEC ROW CHANGED: REQ-LOOP-001" $G M2
reset
grep -v '^| REQ-LOOP-003 ' docs/SPEC.md >"$tmp/spec" && cp "$tmp/spec" docs/SPEC.md
expect "scope: SPEC row removed fails" 1 "SPEC ROW CHANGED: REQ-LOOP-003 was removed" $G M2
reset
expect "scope: clean tree passes" 0 "PASS" $G M3
expect "scope: bad milestone" 2 "usage" $G M9
expect "scope: no argument" 2 "usage" $G
for m in 0 1 2 3 4 5 6 7; do
	for line in 'docs/evidence/**' 'docs/demo/**' 'docs/BUILD_NOTES.md' 'docs/SPRITE_FUSION_LEDGER.md' 'docs/ASSETS.md' 'docs/SPEC.md'; do
		got="$(awk -v sec="[M$m]" '/^\[/ { f = ($0 == sec); next } f && $0 == l { print "yes" }' l="$line" docs/scope.txt)"
		if [ "$got" = "yes" ]; then ok; else bad "scope.txt: [M$m] lacks the shared line $line"; fi
	done
done
# scope.txt must never list the locked file
if grep -v '^#' docs/scope.txt | grep -qE 'core-rules-mvp-constraints'; then bad "scope.txt lists the locked rules file"; else ok; fi

# --- arch_lint -----------------------------------------------------------------------------
reset
expect "arch: inactive before M3" 0 "inactive before M3" $A M2
expect "arch: bad milestone" 2 "usage" $A M9
expect "arch: M3 with no scenes yet passes" 0 "PASS" $A M3
expect "arch: M3 --final with no scenes fails (rule a)" 1 "(a) screen scene missing" $A M3 --final

# Fixtures: every scene that ARCHITECTURE.md requires, with every named node.
bash scripts/arch_lint.sh --list >"$tmp/req.txt"
if [ "$(wc -l <"$tmp/req.txt")" -lt 50 ]; then bad "arch: --list found fewer than 50 requirement lines"; else ok; fi
while IFS="	" read -r kind file node; do
	if [ ! -f "$file" ]; then put "$file" '[gd_scene format=3]

[node name="Root" type="Control"]'; fi
	[ "$node" = "-" ] || printf '\n[node name="%s" type="Control" parent="."]\n' "$node" >>"$file"
done <"$tmp/req.txt"
commit_all fixtures
expect "arch: all scenes complete, M3 --final passes" 0 "PASS" $A M3 --final
expect "arch: all scenes complete, M5 --final passes (components too)" 0 "PASS" $A M5 --final

# rule (a): a node is missing
grep -v 'name="SeedEdit"' src/ui/screens/TitleScreen.tscn >"$tmp/t.tscn" && cp "$tmp/t.tscn" src/ui/screens/TitleScreen.tscn
commit_all "no SeedEdit"
expect "arch (a): a named node is missing" 1 "TitleScreen.tscn has no node named SeedEdit" $A M3
reset
git reset -q --hard HEAD~1
# rule (a): a scene is missing (milestone gate only)
git rm -q src/ui/screens/PauseScreen.tscn && commit_all "no pause"
expect "arch (a): missing screen passes in slice mode" 0 "PASS" $A M3
expect "arch (a): missing screen fails with --final" 1 "scene missing: src/ui/screens/PauseScreen.tscn" $A M3 --final
git reset -q --hard HEAD~1
# a component is missing: checked only from M5
git rm -q src/ui/components/ToolSlot.tscn && commit_all "no ToolSlot"
expect "arch (a): missing component is not checked at M4" 0 "PASS" $A M4 --final
expect "arch (a): missing component fails at M5 --final" 1 "ToolSlot.tscn" $A M5 --final
git reset -q --hard HEAD~1

# rule (b)
reset
put src/ui/screens/Bad.gd 'extends Control
func _ready() -> void:
	var l := Label.new()'
expect "arch (b): Label.new() in a screen" 1 "(b) node tree built in code: src/ui/screens/Bad.gd:3" $A M3
put src/ui/screens/Bad.gd 'extends Control
func _draw() -> void:
	pass'
expect "arch (b): _draw( in a screen" 1 "(b)" $A M3
put src/ui/components/Bad.gd '@tool
extends Control'
expect "arch (b): @tool in a component" 1 "src/ui/components/Bad.gd:1" $A M3
rm -f src/ui/screens/Bad.gd src/ui/components/Bad.gd
put src/ui/screens/Good.gd 'extends Control
# no Label.new() here
const Row := preload("res://src/ui/components/Tile.tscn")
func _ready() -> void:
	var r := Row.instantiate()
	var m := TitleModel.new()'
put src/ui/components/BeltDeck.gd 'extends Control
func _draw() -> void:
	pass'
expect "arch (b): instantiate(), a comment, a model .new() and BeltDeck _draw( pass" 0 "PASS" $A M3

# rule (c)
reset
put src/ui/screens/Extra.tscn '[gd_scene format=3]'
expect "arch (c): new .tscn with no BUILD_NOTES row" 1 "(c) src/ui/screens/Extra.tscn changed" $A M3
add_row M3 "Rulings" "| 2026-01-01 | S3-01 | uses src/ui/screens/Extra.tscn | x | y |"
expect "arch (c): a Rulings row does not count" 1 "(c)" $A M3
add_row M2 "MCP calls" "| 2026-01-01 | S3-01 | scene_open | src/ui/screens/Extra.tscn | x |"
expect "arch (c): a row under the wrong milestone does not count" 1 "(c)" $A M3
add_row M3 "MCP calls" "| 2026-01-01 | S3-01 | scene_open | xsrc/ui/screens/Extra.tscn | x |"
expect "arch (c): a longer path does not count" 1 "(c)" $A M3
reset
put src/ui/screens/Extra.tscn '[gd_scene format=3]'
add_row M3 "MCP calls" "| 2026-01-01 | S3-01 | scene_open | src/ui/screens/Extra.tscn | x |"
expect "arch (c): a row in MCP calls counts" 0 "PASS" $A M3
reset
put assets/data/cards/slow.tres '[gd_resource format=3]'
expect "arch (c): a new .tres with no row" 1 "(c) assets/data/cards/slow.tres" $A M3
add_row M3 "Hand-written fallback" "| 2026-01-01 | S3-02 | assets/data/cards/slow.tres | no tool |"
expect "arch (c): a row in Hand-written fallback counts" 0 "PASS" $A M3
reset
put addons/godot_mcp_toolkit/x.tscn '[gd_scene format=3]'
expect "arch (c): addons are not checked" 0 "PASS" $A M3

# painters
reset
put src/ui/draw/TilePainter.gd 'extends RefCounted'
put src/ui/tutorial/chrome/BeltDeck.gd 'extends Control'
expect "arch: a painter passes in slice mode at M5" 0 "PASS" $A M5
expect "arch: a painter fails at M5 --final" 1 "(painter) src/ui/draw/TilePainter.gd" $A M5 --final
expect "arch: a painter is not checked at M4 --final" 0 "PASS" $A M4 --final
rm src/ui/draw/TilePainter.gd
expect "arch: BeltDeck.gd alone passes at M5 --final" 0 "PASS" $A M5 --final

# arch_lint rule (c) on chained branches: scenes of the milestone before need no row in this one.
reset
git checkout -q -b m2-chain
put assets/levels/old.tscn '[gd_scene format=3]'
commit_all "S2-05: a scene of M2"
git checkout -q -b m3-chain
expect "arch (c): chained branch, a scene of the milestone before needs no M3 row" 0 "PASS" $A M3
put src/ui/screens/Extra.tscn '[gd_scene format=3]'
commit_all "S3-01: a scene of M3"
expect "arch (c): chained branch, a scene of this milestone still needs its row" 1 "(c) src/ui/screens/Extra.tscn" $A M3
git checkout -q main && git branch -q -D m3-chain m2-chain && reset

# --- gate_lib.sh: notes_has_rows (G2 check 3, from M1) ---------------------------------------
. scripts/gate_lib.sh
if notes_has_rows 1 docs/BUILD_NOTES.md; then bad "notes: the empty template has no filled row"; else ok; fi
add_row M1 "Rulings" "| <YYYY-MM-DD> | <slice> | <ruling> | | |"
if notes_has_rows 1 docs/BUILD_NOTES.md; then bad "notes: a placeholder row does not count"; else ok; fi
add_row M2 "Rulings" "| 2026-01-01 | S2-01 | done: session moved | x | y |"
if notes_has_rows 1 docs/BUILD_NOTES.md; then bad "notes: a row under another milestone does not count"; else ok; fi
add_row M1 "MCP calls" "| 2026-01-01 | S1-02 | scene_open | src/ui/tutorial/SideMeters.tscn | tests.txt |"
if notes_has_rows 1 docs/BUILD_NOTES.md; then ok; else bad "notes: a filled row counts"; fi
reset

# --- gate_lib.sh: art_check (G1 art checks, from M4) ----------------------------------------
. scripts/gate_lib.sh
expect "art: a missing script gives SKIP and exit 0" 0 "SKIP: lock: scripts/art/palette_lock.py not built yet" \
	art_check lock scripts/art/palette_lock.py assets/sprites
put scripts/art/palette_lock.py 'import sys
sys.exit(0 if sys.argv[1:] == ["assets/sprites"] else 3)'
expect "art: a passing script gives PASS and exit 0 (arguments passed on)" 0 "PASS: lock" \
	art_check lock scripts/art/palette_lock.py assets/sprites
put scripts/art/palette_lock.py 'import sys
print("off palette: a.png 3,4 #ff0000")
sys.exit(1)'
expect "art: a failing script gives FAIL and exit 1" 1 "FAIL: lock" art_check lock scripts/art/palette_lock.py assets/sprites
expect "art: a failing script shows its output" 1 "  art: off palette: a.png 3,4 #ff0000" \
	art_check lock scripts/art/palette_lock.py assets/sprites
put scripts/art/palette_lock.py 'import sys
sys.exit(2)'
expect "art: any other non-zero exit is a FAIL" 1 "FAIL: lock" art_check lock scripts/art/palette_lock.py assets/sprites
put scripts/art/palette_lock.py 'import os, sys
sys.exit(0 if os.environ.get("PYTHONPATH") is None or sys.flags.isolated else 1)'
expect "art: the script runs with python3 -I" 0 "PASS: lock" env PYTHONPATH=/x bash -c '. scripts/gate_lib.sh; art_check lock scripts/art/palette_lock.py'
expect "art: no python3 gives TOOL MISSING and exit 2" 2 "TOOL MISSING: python3" \
	env PATH=/nonexistent "$BASH" -c '. scripts/gate_lib.sh; art_check lock scripts/art/palette_lock.py'
reset
# gates.sh wiring: both art checks run in G1 from M4, and M4 G2 needs board.png. The gate never gets weaker.
gs="$src_root/scripts/gates.sh"
if grep -qF 'art_check "palette lock' "$gs" && grep -qF 'scripts/art/palette_lock.py assets/sprites' "$gs"; then ok; else bad "gates: G1 does not run palette_lock.py on assets/sprites"; fi
if grep -qF 'scripts/art/art_audit.py' "$gs"; then ok; else bad "gates: G1 does not run art_audit.py"; fi
if grep -qE '\[ "\$n" -ge 4 \]' "$gs"; then ok; else bad "gates: the art checks are not limited to M4 and later"; fi
if grep -qE '\[ "\$rc" -eq 1 \] && fails=' "$gs"; then ok; else bad "gates: an art check FAIL does not count as a failure"; fi
if grep -qE '4\) need=.*palette-lock\.txt.*sprites-sheet\.png.*board\.png' "$gs"; then ok; else bad "gates: the M4 evidence list lacks palette-lock.txt, sprites-sheet.png or board.png"; fi

# --- run_tests.sh and export_web.sh find Godot and set GODOT_MCP_RUNTIME=0 (fake godot) -----------
fake="$tmp/fakebin"
mkdir -p "$fake"
cat >"$fake/godot" <<'FAKE'
#!/usr/bin/env bash
echo "fake godot runtime=${GODOT_MCP_RUNTIME:-unset} args=$*" >>"$FAKE_LOG"
case "$*" in *gut_cmdln*) echo "All tests passed" ;; esac
case "$*" in *--export-release*) for a in "$@"; do last="$a"; done; mkdir -p "$(dirname "$last")"; : >"$last" ;; esac
exit 0
FAKE
chmod +x "$fake/godot"
cp "$fake/godot" "$fake/godot-other"
export FAKE_LOG="$tmp/fake.log"
: >"$FAKE_LOG"
expect "run_tests: finds godot on PATH" 0 "All tests passed" env -u GODOT PATH="$fake:$PATH" bash scripts/run_tests.sh
if grep -q 'runtime=0 .*gut_cmdln' "$FAKE_LOG" && ! grep -q 'runtime=unset\|runtime=1' "$FAKE_LOG"; then ok; else bad "run_tests: godot ran without GODOT_MCP_RUNTIME=0"; fi
: >"$FAKE_LOG"
expect "run_tests: GODOT wins over PATH" 0 "All tests passed" env GODOT="$fake/godot-other" GODOT_MCP_RUNTIME=1 PATH="$PATH" bash scripts/run_tests.sh
if grep -q 'runtime=0' "$FAKE_LOG" && ! grep -q 'runtime=1' "$FAKE_LOG"; then ok; else bad "run_tests: GODOT_MCP_RUNTIME=1 from the caller was not overridden"; fi
: >"$FAKE_LOG"
expect "export_web: finds godot on PATH and builds" 0 "Built build/web" env -u GODOT PATH="$fake:$PATH" bash scripts/export_web.sh
if grep -q 'runtime=0 .*--export-release' "$FAKE_LOG" && [ -f build/web/index.html ]; then ok; else bad "export_web: no export with GODOT_MCP_RUNTIME=0"; fi
if ls /Applications/Godot*.app/Contents/MacOS/Godot >/dev/null 2>&1 || command -v godot >/dev/null 2>&1; then
	ok # a real Godot is installed: the "missing" case cannot be tested here
else
	expect "run_tests: no godot gives TOOL MISSING and exit 2" 2 "TOOL MISSING: godot" env -u GODOT bash scripts/run_tests.sh
	expect "export_web: no godot gives TOOL MISSING and exit 2" 2 "TOOL MISSING: godot" env -u GODOT bash scripts/export_web.sh
fi
reset

echo "test_guardrails: $pass_n passed, $fail_n failed"
[ "$fail_n" -eq 0 ]
