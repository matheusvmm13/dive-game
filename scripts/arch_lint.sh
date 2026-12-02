#!/usr/bin/env bash
# Architecture lint: the MCP-use guardrail. Usage: bash scripts/arch_lint.sh <M0..M7> [--final] [base-ref]
#        bash scripts/arch_lint.sh --list      (print the scenes and nodes that ARCHITECTURE.md requires)
# A script cannot prove who made a scene. It checks the OUTCOME that scene authoring through the
# Godot MCP Toolkit produces. Before M3 it prints "inactive before M3" and exits 0.
# From M3 it fails when:
#   (a) a screen listed in docs/ARCHITECTURE.md (from M5: also a component) has a .tscn that lacks a
#       named node of its table row. A missing .tscn fails only with --final (gates.sh passes it in G2),
#       because the scenes are made slice by slice. Without --final a missing .tscn is an INFO line.
#   (b) a script under src/ui/screens/ or src/ui/components/ builds a node tree in code
#       (Control.new(), Label.new(), Button.new(), TextureRect.new() and the like, _draw(, @tool).
#       PackedScene.instantiate() is allowed. The file BeltDeck.gd may keep _draw( (ARCHITECTURE open question 7).
#   (c) a .tscn or .tres (outside addons/) changed with its path missing from the "MCP calls" or
#       "Hand-written fallback" table of the "## M<N>" section of docs/BUILD_NOTES.md.
# From M5, with --final, it also fails when src/ui/draw/ or src/ui/tutorial/chrome/ still holds a painter
# (any .gd file there, except BeltDeck.gd).
# Changed paths are found as in scope_guard.sh (base ref: milestone_base in scripts/gate_lib.sh: the argument,
# else the newest commit whose subject does not start with "S<N>-", else the merge-base with the default branch).
# Exit 0: pass. Exit 1: a rule failed (one FAIL line each). Exit 2: usage error.
# bash 3.2 compatible. Rule (a) needs python3 (check_docs.sh needs it too); without it a WARN prints.
set -u
cd "$(dirname "$0")/.." || exit 2

arch="docs/ARCHITECTURE.md"
notes="docs/BUILD_NOTES.md"

# --- Rule (a) data: required scenes and nodes, from the Screens and Components tables ---
# Output lines: kind<TAB>file<TAB>node   (kind is "screen" or "component"; node "-" means only the file)
required_list() {
	python3 -I - "$arch" "$@" <<'PY'
import re, sys
CLASSES = set("""Control Panel PanelContainer Label Button TextureRect HBoxContainer VBoxContainer GridContainer
LineEdit TileMapLayer ColorRect NinePatchRect TextureProgressBar ConfirmationDialog Node Node2D CanvasLayer
MarginContainer CenterContainer ScrollContainer RichTextLabel CheckBox CheckButton HSlider TextureButton Sprite2D
AnimatedSprite2D CPUParticles2D Timer AudioStreamPlayer AnimationPlayer ProgressBar OptionButton Container""".split())
lines = open(sys.argv[1], encoding="utf-8").read().split("\n")
mode = sys.argv[2] if len(sys.argv) > 2 else "list"
out = []
section = None
for line in lines:
    if line.startswith("#### Screens"):
        section = "screen"; continue
    if line.startswith("#### Components"):
        section = "component"; continue
    if re.match(r"#{1,4} ", line):
        section = None; continue
    if section is None or not line.startswith("|") or ":---" in line:
        continue
    cells = [c.strip() for c in line.strip().strip("|").split("|")]
    if len(cells) < 3:
        continue
    t1 = re.findall(r"`([^`]*)`", cells[0])
    t2 = re.findall(r"`([^`]*)`", cells[1])
    if section == "screen":
        if len(t2) < 2:
            continue
        name = t2[1]; path = "src/ui/screens/%s.tscn" % name; kids = cells[2]
    else:
        if not t1:
            continue
        name = t1[0]; path = "src/ui/components/%s.tscn" % name; kids = cells[2]
    if kids.strip() in ("", "-"):
        out.append((section, path, "-")); continue
    out.append((section, path, "-"))
    seen = set()
    skips = []
    for m in re.finditer(r"`([^`]*)`", kids):
        tok = m.group(1)
        before = kids[:m.start()]
        if re.search(r"\b(of|one)\s+(\d+\s+)?$", before) or re.search(r"\d+\s+$", before):
            # an instance of a repeated item: skip it and the rest of its group
            depth = 0
            end = len(kids)
            for i in range(m.end(), len(kids)):
                ch = kids[i]
                if ch == "(":
                    depth += 1
                elif ch == ")":
                    if depth == 0:
                        end = i; break
                    depth -= 1
            skips.append((m.start(), end))
            continue
        if any(lo <= m.start() < hi for lo, hi in skips):
            continue
        if kids[m.end() + 1:].startswith(" children"):
            continue  # nodes that the code adds at run time
        if not re.match(r"^[A-Z][A-Za-z0-9]*(/[A-Z][A-Za-z0-9]*)*$", tok):
            continue
        if not re.search(r"[a-z]", tok) or tok in CLASSES:
            continue
        for part in tok.split("/"):
            if part in CLASSES or part in seen:
                continue
            seen.add(part)
            out.append((section, path, part))
if mode == "list":
    for kind, path, node in out:
        print("%s\t%s\t%s" % (kind, path, node))
    sys.exit(0)
# mode "check": <n> <final>. Print FAIL, INFO and CHECKED lines.
n, final = int(sys.argv[3]), sys.argv[4] == "1"
import os
wanted = {}
order = []
for kind, path, node in out:
    if path not in wanted:
        wanted[path] = (kind, [])
        order.append(path)
    if node != "-":
        wanted[path][1].append(node)
checked = 0
for path in order:
    kind, nodes = wanted[path]
    if kind == "component" and n < 5:
        continue
    if not os.path.isfile(path):
        if final:
            print("FAIL: (a) %s scene missing: %s" % (kind, path))
        else:
            print("INFO: %s not present yet (a missing scene fails in the milestone gate)" % path)
        continue
    checked += 1
    text = open(path, encoding="utf-8", errors="replace").read()
    for node in nodes:
        if not re.search(r'^\[node name="%s"' % re.escape(node), text, re.M):
            print("FAIL: (a) %s has no node named %s (ARCHITECTURE.md table)" % (path, node))
print("CHECKED %d" % checked)
PY
}

if [ "${1:-}" = "--list" ]; then
	required_list
	exit 0
fi

usage() { echo "usage: bash scripts/arch_lint.sh <M0..M7> [--final] [base-ref]" >&2; exit 2; }
ms="${1:-}"
case "$ms" in
	[Mm][0-7]) n="${ms#[Mm]}" ;;
	[0-7]) n="$ms" ;;
	*) usage ;;
esac
shift
final=0
base_arg=""
for a in "$@"; do
	case "$a" in --final) final=1 ;; *) base_arg="$a" ;; esac
done

if [ "$n" -lt 3 ]; then
	echo "arch_lint: inactive before M3 (milestone M$n)"
	exit 0
fi

fails=0
fail() { echo "FAIL: $1"; fails=$((fails + 1)); }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# --- Rule (a): named nodes and scenes ---------------------------------------------------
checked=0
if ! command -v python3 >/dev/null 2>&1; then
	echo "WARN: python3 not found, rule (a) skipped"
elif [ ! -f "$arch" ]; then
	fail "(a) $arch not found"
else
	required_list check "$n" "$final" >"$tmp/a.txt"
	if ! grep -q '^CHECKED' "$tmp/a.txt"; then
		fail "(a) the check of $arch did not run (table format changed?)"
	fi
	while IFS= read -r l; do
		case "$l" in
			FAIL:*) fail "${l#FAIL: }" ;;
			INFO:*) echo "$l" ;;
			CHECKED*) checked="${l#CHECKED }" ;;
		esac
	done <"$tmp/a.txt"
fi

# --- Rule (b): no node tree built in code ------------------------------------------------
classes='Control|Label|Button|TextureRect|Panel|PanelContainer|VBoxContainer|HBoxContainer|GridContainer|MarginContainer|CenterContainer|ScrollContainer|ColorRect|NinePatchRect|LineEdit|CheckBox|HSlider|ProgressBar|TextureProgressBar|RichTextLabel|Node|Node2D|Sprite2D|CanvasLayer|TileMapLayer'
for d in src/ui/screens src/ui/components; do
	[ -d "$d" ] || continue
	find "$d" -type f -name '*.gd' | sort >"$tmp/gd.txt"
	while IFS= read -r f; do
		[ -z "$f" ] && continue
		grep -nE "(^|[^A-Za-z0-9_])($classes)\.new\(" "$f" | grep -vE '^[0-9]+:[[:space:]]*#' | sed "s|^|$f:|" >"$tmp/b.txt"
		if [ "$(basename "$f")" != "BeltDeck.gd" ]; then
			grep -nE '(^|[^A-Za-z0-9_])_draw\(' "$f" | grep -vE '^[0-9]+:[[:space:]]*#' | sed "s|^|$f:|" >>"$tmp/b.txt"
		fi
		grep -nE '^[[:space:]]*@tool([[:space:]]|$)' "$f" | sed "s|^|$f:|" >>"$tmp/b.txt"
		if [ -s "$tmp/b.txt" ]; then
			while IFS= read -r l; do fail "(b) node tree built in code: $l"; done <"$tmp/b.txt"
		fi
	done <"$tmp/gd.txt"
done

# --- Rule (c): each changed .tscn or .tres has a BUILD_NOTES line ------------------------
. scripts/gate_lib.sh
base="$(milestone_base "$n" "$base_arg")"
if ! git rev-parse --verify -q "$base^{tree}" >/dev/null 2>&1; then
	echo "arch_lint: unknown base ref: $base" >&2
	exit 2
fi
{ git -c core.quotepath=off diff --name-only --no-renames "$base" -- 2>/dev/null
	git -c core.quotepath=off ls-files --others --exclude-standard 2>/dev/null; } | sort -u \
	| grep -E '\.(tscn|tres)$' | grep -vE '^addons/' >"$tmp/scenes.txt"

# Table rows of the "MCP calls" and "Hand-written fallback" tables under "## M<N>".
if [ -f "$notes" ]; then
	awk -v ms="M$n" '
		/^## / { insec = ($2 == ms); sub_ok = 0; next }
		/^### / { sub_ok = ($0 ~ /^### (MCP calls|Hand-written fallback)[[:space:]]*$/); next }
		insec && sub_ok && /^\|/ { print }
	' "$notes" >"$tmp/rows.txt"
else
	: >"$tmp/rows.txt"
fi
scene_count=0
while IFS= read -r p; do
	[ -z "$p" ] && continue
	[ -f "$p" ] || continue # a deleted scene needs no row
	scene_count=$((scene_count + 1))
	# the path must stand alone: no path character before it, no letter or digit after it
	if ! awk -v p="$p" '
		{ s = $0
		  while ((i = index(s, p)) > 0) {
			b = (i > 1) ? substr(s, i - 1, 1) : " "
			a = substr(s, i + length(p), 1)
			if (b !~ "[A-Za-z0-9_./-]" && a !~ "[A-Za-z0-9_]") { found = 1; exit }
			s = substr(s, i + length(p))
		  } }
		END { exit !found }' "$tmp/rows.txt"; then
		fail "(c) $p changed, but $notes has no row with this path under \"## M$n\" (MCP calls or Hand-written fallback)"
	fi
done <"$tmp/scenes.txt"

# --- Painters (from M5, milestone gate only) ---------------------------------------------
if [ "$n" -ge 5 ] && [ "$final" -eq 1 ]; then
	for d in src/ui/draw src/ui/tutorial/chrome; do
		[ -d "$d" ] || continue
		find "$d" -type f -name '*.gd' ! -name 'BeltDeck.gd' | sort >"$tmp/painters.txt"
		while IFS= read -r f; do
			[ -z "$f" ] && continue
			fail "(painter) $f still exists (M5 replaces every painter with a scene)"
		done <"$tmp/painters.txt"
	done
fi

if [ "$fails" -gt 0 ]; then
	echo "FAIL: arch_lint M$n: $fails problem(s)"
	exit 1
fi
echo "PASS: arch_lint M$n: $checked scene(s) checked for named nodes, $scene_count changed scene or resource file(s) in BUILD_NOTES$([ "$final" -eq 1 ] && echo ', milestone gate mode')"
exit 0
