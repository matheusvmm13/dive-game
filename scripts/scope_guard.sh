#!/usr/bin/env bash
# Scope guard. Usage: bash scripts/scope_guard.sh <M0..M7> [base-ref]
# Exit 0: every changed path matches a glob in the [M<N>] section of docs/scope.txt,
#         and no changed path is a locked file.
# Exit 1: one line per offending path ("OUT OF SCOPE: <path>" or "LOCKED: <path>").
#         Also exit 1 ("SPEC ROW CHANGED: <id> ...") when docs/SPEC.md changed in a cell other than
#         "Test or evidence" (ID, Rule, Status, Milestone), or when a REQ row was added or removed.
# Exit 2: usage error, or the section is missing or empty.
# Changed paths = git diff --name-only against the base ref, plus untracked files (not ignored).
# Base ref (milestone_base in scripts/gate_lib.sh): the argument, else the newest commit on HEAD whose
# subject does not start with "S<N>-" (the start of the milestone, also on a chained branch), else the
# merge-base with the default branch, else HEAD~1, else HEAD, else the empty tree.
# A path that ends in .uid or .import is matched as the file that it belongs to (Godot sidecar files).
# Paths under assets/audio/music/ are skipped: the owner's local music files (git-ignored, license).
# bash 3.2 compatible.
set -u
cd "$(dirname "$0")/.." || exit 2

usage() { echo "usage: bash scripts/scope_guard.sh <M0..M7> [base-ref]" >&2; exit 2; }
ms="${1:-}"
case "$ms" in
	[Mm][0-7]) n="${ms#[Mm]}" ;;
	[0-7]) n="$ms" ;;
	*) usage ;;
esac
base_arg="${2:-}"
scope_file="docs/scope.txt"
[ -f "$scope_file" ] || { echo "scope_guard: $scope_file not found" >&2; exit 2; }

# Files that no section may ever allow.
locked="docs/core-rules-mvp-constraints.md
docs/.locked-rules.sha256"

# --- Base ref ---------------------------------------------------------------------------
. scripts/gate_lib.sh
base="$(milestone_base "$n" "$base_arg")"
if ! git rev-parse --verify -q "$base^{tree}" >/dev/null 2>&1; then
	echo "scope_guard: unknown base ref: $base" >&2
	exit 2
fi

# --- Globs of the milestone section -----------------------------------------------------
globs="$(awk -v sec="[M$n]" '
	/^[[:space:]]*\[/ { gsub(/[[:space:]]/, "", $0); f = ($0 == sec); next }
	f { sub(/^[[:space:]]+/, ""); sub(/[[:space:]]+$/, ""); if ($0 != "" && substr($0, 1, 1) != "#") print }
' "$scope_file")"
if [ -z "$globs" ]; then
	echo "scope_guard: section [M$n] is missing or empty in $scope_file" >&2
	exit 2
fi

# glob -> ERE: "**" is any text, "*" is any text without "/".
glob_to_re() {
	printf '%s' "$1" | sed -e 's/[][(){}.+?^$|\\]/\\&/g' -e 's/\*\*/@@DS@@/g' -e 's/\*/[^\/]*/g' -e 's/@@DS@@/.*/g'
}
alt=""
while IFS= read -r g; do
	[ -z "$g" ] && continue
	re="$(glob_to_re "$g")"
	if [ -z "$alt" ]; then alt="$re"; else alt="$alt|$re"; fi
done <<EOF
$globs
EOF
full_re="^($alt)\$"

# --- Changed paths ----------------------------------------------------------------------
changed="$( { git -c core.quotepath=off diff --name-only --no-renames "$base" -- 2>/dev/null
	git -c core.quotepath=off ls-files --others --exclude-standard 2>/dev/null; } | sort -u)"

bad=0
count=0
while IFS= read -r p; do
	[ -z "$p" ] && continue
	case "$p" in assets/audio/music/*) continue ;; esac # the owner's local music files
	count=$((count + 1))
	norm="$p"
	case "$p" in *.uid) norm="${p%.uid}" ;; *.import) norm="${p%.import}" ;; esac
	is_locked=0
	while IFS= read -r l; do
		{ [ "$p" = "$l" ] || [ "$norm" = "$l" ]; } && is_locked=1
	done <<EOF
$locked
EOF
	if [ "$is_locked" -eq 1 ]; then
		echo "LOCKED: $p"
		bad=$((bad + 1))
	elif ! [[ $norm =~ $full_re ]]; then
		echo "OUT OF SCOPE: $p"
		bad=$((bad + 1))
	fi
done <<EOF
$changed
EOF

# --- SPEC rows: only the "Test or evidence" cell may change -------------------------------
# Columns: | ID | Rule | Test or evidence | Status | Milestone |. Cells 1, 2, 4 and 5 stay as in the base.
spec="docs/SPEC.md"
if printf '%s\n' "$changed" | grep -qxF "$spec" && git cat-file -e "$base:$spec" 2>/dev/null; then
	spec_tmp="$(mktemp -d)"
	spec_rows() {
		awk -F'|' '/^[[:space:]]*\|[[:space:]]*[*`]*REQ-[A-Z]+-[0-9][0-9][0-9]/ {
			id = $2; gsub(/[[:space:]*`]/, "", id)
			k = $2 "|" $3 "|" $5 "|" $6; gsub(/[[:space:]]+/, " ", k)
			print id "\t" NF "\t" k }'
	}
	git show "$base:$spec" 2>/dev/null | spec_rows >"$spec_tmp/old"
	spec_rows <"$spec" >"$spec_tmp/new"
	spec_bad="$(awk -F'\t' '
		NR == FNR { old[$1] = $2 "\t" $3; next }
		{ seen[$1] = 1
		  if (!($1 in old)) print "SPEC ROW CHANGED: " $1 " was added (REQ ids never change)"
		  else if (old[$1] != $2 "\t" $3) print "SPEC ROW CHANGED: " $1 " (only the Test or evidence cell may change)" }
		END { for (i in old) if (!(i in seen)) print "SPEC ROW CHANGED: " i " was removed (REQ ids never change)" }
	' "$spec_tmp/old" "$spec_tmp/new" | sort)"
	rm -rf "$spec_tmp"
	if [ -n "$spec_bad" ]; then
		printf '%s\n' "$spec_bad"
		bad=$((bad + $(printf '%s\n' "$spec_bad" | grep -c .)))
	fi
fi

if [ "$bad" -gt 0 ]; then
	echo "FAIL: scope_guard M$n: $bad of $count changed path(s) outside the scope (base $base)"
	exit 1
fi
echo "PASS: scope_guard M$n: $count changed path(s), all in scope (base $base)"
exit 0
