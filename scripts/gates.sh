#!/usr/bin/env bash
# Gate runner. Usage: bash scripts/gates.sh <g0|g1|g2> [milestone]
# Milestone: M0..M7 (or 0..7). Fallbacks: $MILESTONE, then the branch name m<N>-<slug>.
# Exit 0: pass. Exit 1: a gate check failed. Exit 2: a required tool is missing (Godot);
# exit 2 wins over exit 1, and every check that needs no Godot still runs first.
# Each step prints PASS:, FAIL:, WARN: or SKIP:. docs/GATES.md defines the gates.
# bash 3.2 compatible. Not "set -e" on purpose: every check must run.
set -u
cd "$(dirname "$0")/.." || exit 1
export GODOT_MCP_RUNTIME=0 # the Godot MCP runtime autoload must never start in a gate run

usage() { echo "usage: bash scripts/gates.sh <g0|g1|g2> [M0..M7]" >&2; exit 1; }
gate="${1:-}"
case "$gate" in g0) lvl=0 ;; g1) lvl=1 ;; g2) lvl=2 ;; *) usage ;; esac
ms="${2:-${MILESTONE:-}}"
if [ -z "$ms" ]; then
	branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
	case "$branch" in m[0-7]-*) ms="${branch%%-*}" ;; esac
fi
n=""
case "$ms" in
	[Mm][0-7] | [0-7]) n="${ms#[Mm]}" ;;
	"") ;;
	*) usage ;;
esac

fails=0
missing=0
pymissing=0 # python3 missing for an art check (exit 2, like Godot)
pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; fails=$((fails + 1)); }
warn() { echo "WARN: $1"; }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
label="unknown"; [ -n "$n" ] && label="M$n"
echo "gate $gate, milestone $label"

# --- Find Godot: $GODOT, then godot on PATH, then the macOS app bundle (scripts/gate_lib.sh) ----
. scripts/gate_lib.sh
godot="$(find_godot)"

# --- G0: checks that need no Godot ----------------------------------------------------
if bash scripts/check_docs.sh >"$tmp/docs.txt" 2>&1; then
	pass "check_docs.sh"
else
	fail "check_docs.sh (its lines follow)"
	sed 's/^/  docs: /' "$tmp/docs.txt"
fi

core_bad="$(grep -rnE '^[[:space:]]*(class_name[[:space:]]+[A-Za-z0-9_]+[[:space:]]+)?extends[[:space:]]+(Node|Node2D|Node3D|Control|CanvasItem|CanvasLayer|Container|Resource|Sprite2D|TileMapLayer|Label|Button|Panel|Window|Viewport)\b' src/core 2>/dev/null)"
if [ -n "$core_bad" ]; then
	fail "core purity: a script in src/core extends a Node, Control or Resource type"
	echo "$core_bad" | sed 's/^/  core: /'
else
	pass "core purity: no Node, Control or Resource base in src/core"
fi

for f in scripts/run_tests.sh scripts/export_web.sh .github/workflows/tests.yml; do
	case "$f" in .github/*) [ -f "$f" ] || continue ;; esac # CI file: checked when present
	if grep -qE 'GODOT_MCP_RUNTIME[=:][[:space:]]*"?0' "$f" 2>/dev/null; then
		pass "$f sets GODOT_MCP_RUNTIME=0"
	else
		fail "$f does not set GODOT_MCP_RUNTIME=0 (backlog R-01)"
	fi
done

if [ -f scripts/arch_lint.sh ]; then
	if [ -z "$n" ]; then
		warn "arch_lint.sh skipped: milestone unknown"
	elif [ "$n" -ge 3 ]; then
		final=""; [ "$lvl" -ge 2 ] && final="--final" # G2: a missing scene and a leftover painter fail too
		if bash scripts/arch_lint.sh "M$n" $final >"$tmp/arch.txt" 2>&1; then pass "arch_lint.sh M$n"; else
			fail "arch_lint.sh M$n (its lines follow)"
			sed 's/^/  arch: /' "$tmp/arch.txt"
		fi
	else
		pass "arch_lint.sh inactive before M3"
	fi
else
	warn "scripts/arch_lint.sh not present; skipped"
fi

# --- G1: checks that need no Godot ----------------------------------------------------
if [ "$lvl" -ge 1 ]; then
	if [ -f scripts/scope_guard.sh ] && [ -n "$n" ]; then
		if bash scripts/scope_guard.sh "M$n" >"$tmp/scope.txt" 2>&1; then pass "scope_guard.sh M$n"; else
			fail "scope_guard.sh M$n (its lines follow)"
			sed 's/^/  scope: /' "$tmp/scope.txt"
		fi
	else
		warn "scope_guard.sh skipped (file not present or milestone unknown)"
	fi

	# Art checks from M4 (docs/ART_BIBLE.md section 13). Slice S4-01 builds the scripts; until then: SKIP.
	if [ -n "$n" ] && [ "$n" -ge 4 ]; then
		art_check "palette lock: every pixel of assets/sprites on the 16 colours or alpha 0" scripts/art/palette_lock.py assets/sprites
		rc=$?; [ "$rc" -eq 1 ] && fails=$((fails + 1)); [ "$rc" -eq 2 ] && pymissing=1
		art_check "art audit: names, folders, sizes, no partial alpha" scripts/art/art_audit.py
		rc=$?; [ "$rc" -eq 1 ] && fails=$((fails + 1)); [ "$rc" -eq 2 ] && pymissing=1
	fi

	# Traceability: one WARN line only, core areas only (owner policy: tests are optional).
	if ! command -v python3 >/dev/null 2>&1; then
		warn "traceability scan skipped: python3 not found"
	else
		python3 -I - "$PWD" "${n:-}" <<'PY'
import os, re, sys
root, ms = sys.argv[1], sys.argv[2]
core = {"LOOP", "BELT", "CARD", "TILE", "RELIC", "BENCH", "TOOL", "RUN", "SAVE"}
names = ""
for d, _, files in os.walk(os.path.join(root, "tests")):
    for f in files:
        if f.endswith(".gd"):
            with open(os.path.join(d, f), encoding="utf-8", errors="replace") as fh:
                names += "\n".join(re.findall(r"func\s+(\w+)", fh.read())) + "\n"
tick, missing = chr(96), []
with open(os.path.join(root, "docs/SPEC.md"), encoding="utf-8") as fh:
    for line in fh:
        m = re.match(r"\|\s*(REQ-([A-Z]+)-(\d{3}))\s*\|", line)
        if not m or m.group(2) not in core or not ms:
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if not cells[4].startswith("M") or int(ms) < int(cells[4][1:]):
            continue
        span = re.search(tick + "([^" + tick + "]*)" + tick, cells[2])
        path = span.group(1).split("::")[0] if span else ""
        if path and os.path.isfile(os.path.join(root, path)):
            continue
        if ("req_%s_%s" % (m.group(2).lower(), m.group(3))) not in names:
            missing.append(m.group(1))
if missing:
    print("WARN: traceability: %d core rows have no test yet (optional): %s" % (len(missing), " ".join(missing[:8]) + (" ..." if len(missing) > 8 else "")))
else:
    print("PASS: traceability: every core row up to milestone %s has a test" % (ms or "unknown"))
PY
	fi
fi

# --- G2: checks that need no Godot ----------------------------------------------------
if [ "$lvl" -ge 2 ]; then
	if [ -z "$n" ]; then
		fail "g2 needs a milestone (argument, \$MILESTONE or an m<N>-<slug> branch)"
	else
		ev="docs/evidence/M$n"
		need="tests.txt mcp-audit.txt"
		screens="title dive bench stratum_result run_end codex settings pause"
		case "$n" in
			0) need="$need godot-version.txt mcp-probe.txt" ;;
			1) need="$need dive-hidden-relics.png" ;;
			2) need="$need sweep.txt run-save.txt dive-stratum.png" ;;
			4) need="$need palette-lock.txt sprites-sheet.png board.png" ;;
			6) need="$need sweep-5-slot.txt sweep-4-slot.txt" ;;
			7) need="$need sweep.txt full-run.txt keyboard-paths.md web-export.txt" ;;
		esac
		if [ "$n" -ge 3 ]; then for s in $screens; do need="$need screen-$s.png"; done; fi
		for f in $need; do
			if [ -s "$ev/$f" ]; then pass "evidence $ev/$f"; else fail "evidence missing or empty: $ev/$f"; fi
		done
		if ! grep -qE "^## M$n( |$)" docs/BUILD_NOTES.md 2>/dev/null; then
			fail "docs/BUILD_NOTES.md missing or has no '## M$n' heading"
		elif [ "$n" -eq 0 ]; then
			pass "BUILD_NOTES.md has the ## M0 heading"
		elif notes_has_rows "$n" docs/BUILD_NOTES.md; then
			pass "BUILD_NOTES.md: the ## M$n section has at least one filled table row"
		else
			fail "docs/BUILD_NOTES.md: the ## M$n section has no filled table row (each slice adds its rows)"
		fi
		if [ -f docs/SPRITE_FUSION_LEDGER.md ]; then pass "SPRITE_FUSION_LEDGER.md exists (row currency: reviewer checks)"; else
			fail "docs/SPRITE_FUSION_LEDGER.md missing"
		fi
		if [ "$n" -eq 7 ]; then
			for f in docs/evidence/ui-021-web-export.md docs/evidence/ui-022-screenshots.md; do
				if [ -s "$f" ]; then pass "polish: manual evidence $f"; else fail "polish: manual evidence missing: $f"; fi
			done
			if grep -qE 'SCRIPT ERROR|ERROR:|WARNING:' "$ev/full-run.txt" 2>/dev/null; then
				fail "polish: full 5-stratum run log $ev/full-run.txt has an error or warning line"
			elif [ -s "$ev/full-run.txt" ]; then pass "polish: full 5-stratum run log has no error or warning line"; fi
			if [ -s "$ev/keyboard-paths.md" ]; then pass "polish: keyboard path evidence for every screen"; else fail "polish: no keyboard path evidence ($ev/keyboard-paths.md)"; fi
			shots=0; for s in $screens; do [ -s "$ev/screen-$s.png" ] && shots=$((shots + 1)); done
			if [ "$shots" -eq 8 ]; then pass "polish: 8 evidence screenshots"; else fail "polish: $shots of 8 evidence screenshots"; fi
			if [ -f tests/unit/ui/test_ui_kit.gd ] && [ -f tests/unit/ui/test_ui_text_is_font_safe.gd ]; then
				pass "polish: contrast and text tests present (they run in the suite)"
			else fail "polish: contrast or text test file missing"; fi
		fi
	fi
fi

# --- Checks that need Godot -----------------------------------------------------------
if [ -z "$godot" ]; then
	echo "TOOL MISSING: godot (install Godot 4.7.2 and set GODOT)"
	missing=1
else
	export GODOT="$godot"
	ver="$("$godot" --version 2>/dev/null | head -n 1)"
	case "$ver" in 4.7.2*) pass "godot $ver at $godot" ;; *) fail "godot version is '$ver', need 4.7.2" ;; esac
	if bash scripts/run_tests.sh >"$tmp/tests.txt" 2>&1; then
		pass "run_tests.sh: the full suite is green"
	else
		fail "run_tests.sh (last 30 lines follow)"
		tail -n 30 "$tmp/tests.txt" | sed 's/^/  tests: /'
	fi
	if [ "$lvl" -ge 2 ] && [ -n "$n" ]; then
		seeds="${SWEEP_SEEDS:-300}"
		if [ "$n" -ge 6 ]; then
			bad_bands=0
			bands="1:90:100 2:70:80 3:60:70 4:50:60 5:40:50" # GDD 10.2 accepted bands
			for b in $bands; do
				s="${b%%:*}"; lo="$(echo "$b" | cut -d: -f2)"; hi="${b##*:}"
				"$godot" --headless -s scripts/balance_sweep.gd -- --seeds="$seeds" --stratum="$s" >"$tmp/sw.txt" 2>&1
				line="$(grep -E "^stratum $s:" "$tmp/sw.txt" | head -n 1)"
				rate="$(echo "$line" | sed -n 's/.*win rate \([0-9][0-9]*\)%.*/\1/p')"
				quota="$(echo "$line" | sed -n 's/.*quota \([0-9][0-9]*\).*/\1/p')"
				best="$(echo "$line" | sed -n 's/.*best first dive \([0-9][0-9]*\).*/\1/p')"
				if [ -z "$rate" ] || [ -z "$quota" ] || [ -z "$best" ]; then
					bad_bands=$((bad_bands + 1))
					fail "sweep stratum $s: cannot parse 'stratum $s: ... quota Q: win rate W% ... best first dive B'. Raw:"
					head -n 3 "$tmp/sw.txt" | sed 's/^/  sweep: /'
					continue
				fi
				if [ "$rate" -ge "$lo" ] && [ "$rate" -le "$hi" ]; then pass "sweep stratum $s: win rate $rate% in band $lo-$hi%"; else
					fail "sweep stratum $s: win rate $rate% outside band $lo-$hi%"; bad_bands=$((bad_bands + 1))
				fi
				if [ "$best" -lt "$quota" ]; then pass "sweep stratum $s: best first dive $best below quota $quota"; else
					fail "sweep stratum $s: best first dive $best not below quota $quota (REQ-RUN-010)"
				fi
			done
			if [ "$n" -eq 7 ]; then
				if [ "$bad_bands" -eq 0 ]; then pass "polish: bot win bands"; else fail "polish: bot win bands ($bad_bands strata not proven)"; fi
			fi
		else
			for l in 0 1 2 3; do
				"$godot" --headless -s scripts/balance_sweep.gd -- --seeds="$seeds" --level="$l" >"$tmp/sw.txt" 2>&1
				line="$(grep -E '^(level|stratum) [0-9]+:' "$tmp/sw.txt" | head -n 1)"
				warn "sweep (informational before M6): ${line:-no summary line; raw: $(head -n 1 "$tmp/sw.txt")}"
			done
		fi
		if bash scripts/export_web.sh >"$tmp/web.txt" 2>&1 && [ -f build/web/index.html ]; then
			pass "Web export builds (build/web/index.html)"
		elif [ "$n" -eq 7 ]; then
			fail "polish: Web export build failed (last 10 lines follow)"
			tail -n 10 "$tmp/web.txt" | sed 's/^/  web: /'
		else
			warn "Web export build failed (informational before M7; export templates may be missing)"
		fi
	fi
fi

echo "summary: $fails failure(s)$([ "$missing" -eq 1 ] && echo ', Godot missing')$([ "$pymissing" -eq 1 ] && echo ', python3 missing')"
[ "$missing" -eq 1 ] && exit 2
[ "$pymissing" -eq 1 ] && exit 2
[ "$fails" -gt 0 ] && exit 1
exit 0
