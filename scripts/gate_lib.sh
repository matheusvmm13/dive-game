#!/usr/bin/env bash
# Shared helpers for the gate scripts. Source it: . "scripts/gate_lib.sh"
# It defines functions only. It changes no state when sourced. bash 3.2 compatible.
#
# find_godot            Prints the path of the Godot binary, or nothing. Order: $GODOT (when it runs),
#                       then godot on PATH, then /Applications/Godot*.app/Contents/MacOS/Godot.
# milestone_base N [R]  Prints the base ref of milestone N for a diff. R (an explicit base ref) wins.
#                       Else: the newest commit on HEAD whose subject does NOT start with "S<N>-"
#                       (every slice commit of milestone N starts with its slice id, so this commit
#                       is the start of the milestone, also when the branch is chained on the branch
#                       of the milestone before it). Else (every commit is a slice commit): the
#                       merge-base with the default branch (origin/HEAD, origin/main, main, master),
#                       else HEAD~1, else HEAD, else the empty tree.
# notes_has_rows N F    Exit 0 when the "## M<N>" section of the notes file F has at least one filled
#                       table row: a "|" line that is not a table header, not a separator and has no
#                       placeholder text ("<...>" or "TODO") and at least one non-empty cell.
# art_check L S [A...]  Runs "python3 -I S A..." (an art script of docs/ASSETS.md section 3) and prints one
#                       line: "SKIP: L: S not built yet" (return 0) when S does not exist, "PASS: L"
#                       (return 0) when it exits 0, "FAIL: L ..." plus its output indented (return 1)
#                       on any other exit, or "TOOL MISSING: python3 ..." (return 2) when S exists and
#                       python3 is not on PATH.

find_godot() {
	_g=""
	if [ -n "${GODOT:-}" ] && command -v "$GODOT" >/dev/null 2>&1; then _g="$(command -v "$GODOT")"; fi
	if [ -z "$_g" ] && command -v godot >/dev/null 2>&1; then _g="$(command -v godot)"; fi
	if [ -z "$_g" ]; then
		for _app in /Applications/Godot*.app/Contents/MacOS/Godot; do
			[ -x "$_app" ] && _g="$_app" && break
		done
	fi
	printf '%s' "$_g"
}

milestone_base() {
	_n="$1"
	_arg="${2:-}"
	if [ -n "$_arg" ]; then
		printf '%s' "$_arg"
		return 0
	fi
	if git rev-parse --verify -q "HEAD^{commit}" >/dev/null 2>&1; then
		_b="$(git log --format='%H %s' HEAD 2>/dev/null | awk -v p="S$_n-" 'index($2, p) != 1 { print $1; exit }')"
		if [ -n "$_b" ]; then
			printf '%s' "$_b"
			return 0
		fi
	fi
	_cands="$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null) origin/main main master"
	for _c in $_cands; do
		if git rev-parse --verify -q "$_c^{commit}" >/dev/null 2>&1; then
			_mb="$(git merge-base HEAD "$_c" 2>/dev/null)"
			if [ -n "$_mb" ]; then
				printf '%s' "$_mb"
				return 0
			fi
		fi
	done
	if git rev-parse --verify -q "HEAD~1^{commit}" >/dev/null 2>&1; then printf '%s' "HEAD~1"
	elif git rev-parse --verify -q "HEAD^{commit}" >/dev/null 2>&1; then printf '%s' "HEAD"
	else git hash-object -t tree /dev/null; fi
}

art_check() {
	_label="$1"
	_script="$2"
	shift 2
	if [ ! -f "$_script" ]; then
		echo "SKIP: $_label: $_script not built yet"
		return 0
	fi
	if ! command -v python3 >/dev/null 2>&1; then
		echo "TOOL MISSING: python3 (needed for $_script)"
		return 2
	fi
	_out="$(python3 -I "$_script" "$@" 2>&1)"
	_rc=$?
	if [ "$_rc" -eq 0 ]; then
		echo "PASS: $_label"
		return 0
	fi
	echo "FAIL: $_label ($_script exit $_rc, its lines follow)"
	printf '%s\n' "$_out" | head -n 40 | sed 's/^/  art: /'
	return 1
}

notes_has_rows() {
	[ -f "$2" ] || return 1
	awk -v ms="M$1" '
		/^## / { insec = ($2 == ms); hdr = 0; next }
		/^### / { hdr = 1; next }
		!insec || !/^\|/ { next }
		hdr { hdr = 0; next }                          # first "|" line under a "###" heading: the header
		/^\|[[:space:]]*:?-+/ { next }                 # separator line
		/<[^>]*>|TODO/ { next }                        # placeholder text
		{ s = $0; gsub(/[|[:space:]]/, "", s); if (s != "") { found = 1; exit } }
		END { exit !found }
	' "$2"
}
