#!/usr/bin/env bash
# Doc checker. Runs all checks, prints one "FAIL:" line per problem, then PASS or exit 1.
# Checks: (1) locked-rules hash, (2) relative links resolve, (3) REQ IDs in GDD == SPEC,
#         (4) credit-cap phrase in ASSETS and the art prompt, (5) required files exist,
#         (6) SPEC test paths of exists/change rows exist on disk.
# Not "set -e" on purpose: every check must run so every failure is printed.
set -u

cd "$(dirname "$0")/.." || exit 1

failures=0
fail() {
	printf 'FAIL: %s\n' "$1"
	failures=$((failures + 1))
}

# --- Check 5: required files ---------------------------------------------------------
required=(
	AGENTS.md
	docs/GDD.md
	docs/SPEC.md
	docs/ARCHITECTURE.md
	docs/ROADMAP.md
	docs/GATES.md
	docs/ASSETS.md
	docs/ART_BIBLE.md
	docs/ASSET_REGISTRY.md
	docs/SPRITE_FUSION_LEDGER.md
	docs/BUILD_NOTES.md
	docs/DECISIONS/README.md
	docs/DEMO.md
	docs/SETUP.md
	docs/prompts/00-kickoff.md
	docs/prompts/10-milestone.md
	docs/prompts/20-art.md
	docs/prompts/30-recovery.md
	scripts/gates.sh
	scripts/scope_guard.sh
	scripts/gate_lib.sh
)
for f in "${required[@]}"; do
	[ -f "$f" ] || fail "missing required file: $f"
done

# --- Check 1: locked rules hash ------------------------------------------------------
locked_rules="docs/core-rules-mvp-constraints.md"
hash_file="docs/.locked-rules.sha256"
if [ ! -f "$locked_rules" ]; then
	fail "missing locked rules file: $locked_rules"
elif [ ! -f "$hash_file" ]; then
	fail "missing hash file: $hash_file"
else
	expected="$(awk '{print $1; exit}' "$hash_file")"
	actual="$(shasum -a 256 "$locked_rules" | awk '{print $1}')"
	if [ "$expected" != "$actual" ]; then
		fail "locked rules changed: $locked_rules (expected $expected, got $actual)"
	fi
fi

# --- Checks 2, 3 and 6: links, REQ IDs, SPEC test paths (python3, stdlib only) ------------------------
py_out="$(python3 -I - "$PWD" <<'PY'
import os
import re
import sys
from urllib.parse import unquote

root = sys.argv[1]
EXCLUDED_DIRS = (".superpowers", "docs/Concept")


def rel(path):
    return os.path.relpath(path, root).replace(os.sep, "/")


def under(path, prefix):
    return path == prefix or path.startswith(prefix + "/")


# Markdown files to scan for links.
md_files = []
if os.path.isfile(os.path.join(root, "AGENTS.md")):
    md_files.append(os.path.join(root, "AGENTS.md"))
for dirpath, dirnames, filenames in os.walk(os.path.join(root, "docs")):
    r = rel(dirpath)
    dirnames[:] = [d for d in dirnames if not any(under(rel(os.path.join(dirpath, d)), x) for x in EXCLUDED_DIRS)]
    for name in filenames:
        if name.endswith(".md"):
            md_files.append(os.path.join(dirpath, name))
md_files.sort()

link_re = re.compile(r'\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+"[^"]*")?\s*\)')
scheme_re = re.compile(r'^[A-Za-z][A-Za-z0-9+.\-]*:')
fence_re = re.compile(r'^\s{0,3}(```+|~~~+)')

for path in md_files:
    in_fence = None
    with open(path, encoding="utf-8") as fh:
        for lineno, line in enumerate(fh, 1):
            m = fence_re.match(line)
            if m:
                marker = m.group(1)[0]
                if in_fence is None:
                    in_fence = marker
                elif in_fence == marker:
                    in_fence = None
                continue
            if in_fence is not None:
                continue
            # Drop inline code spans so example links in backticks are ignored.
            text = re.sub(r'`[^`]*`', '', line)
            for target in link_re.findall(text):
                if scheme_re.match(target) or target.startswith("#"):
                    continue
                target = target.split("#", 1)[0]
                if not target:
                    continue
                target = unquote(target)
                if target.startswith("/"):
                    resolved = os.path.join(root, target.lstrip("/"))
                else:
                    resolved = os.path.join(os.path.dirname(path), target)
                resolved = os.path.normpath(resolved)
                rr = rel(resolved)
                if any(under(rr, x) for x in EXCLUDED_DIRS):
                    continue
                if not os.path.exists(resolved):
                    print("FAIL: broken link in %s:%d -> %s" % (rel(path), lineno, target))

# Check 3: REQ ID sets. Fenced code blocks are skipped in both files.
id_pat = r'REQ-[A-Z]+-[0-9]{3}'


def read(name):
    p = os.path.join(root, name)
    if not os.path.isfile(p):
        return None
    with open(p, encoding="utf-8") as fh:
        return fh.read()


def unfenced(text):
    """Yield (line number, line) for every line outside a fenced code block."""
    in_fence = None
    for lineno, line in enumerate(text.splitlines(), 1):
        m = fence_re.match(line)
        if m:
            marker = m.group(1)[0]
            if in_fence is None:
                in_fence = marker
            elif in_fence == marker:
                in_fence = None
            continue
        if in_fence is None:
            yield lineno, line


gdd = read("docs/GDD.md")
spec = read("docs/SPEC.md")

gdd_ids = set()
if gdd:
    for _, line in unfenced(gdd):
        gdd_ids.update(re.findall(r'\*\*(' + id_pat + r')\*\*', line))

row_re = re.compile(r'^\s*\|\s*[*`]*(' + id_pat + r')[*`]*\s*\|')
spec_ids = set()
spec_rows = []
if spec:
    for lineno, line in unfenced(spec):
        m = row_re.match(line)
        if m:
            spec_ids.add(m.group(1))
            spec_rows.append((m.group(1), [c.strip() for c in line.strip().strip("|").split("|")]))

if gdd is None or spec is None:
    pass  # a missing file is reported by check 5
elif not gdd_ids or not spec_ids:
    if not gdd_ids:
        print("FAIL: no REQ IDs found in docs/GDD.md")
    if not spec_ids:
        print("FAIL: no REQ IDs found in docs/SPEC.md")
else:
    for i in sorted(gdd_ids - spec_ids):
        print("FAIL: %s is in GDD.md but not in SPEC.md" % i)
    for i in sorted(spec_ids - gdd_ids):
        print("FAIL: %s is in SPEC.md but not in GDD.md" % i)

# Check 6: every SPEC row with Status exists or change names a real test file.
# Columns: ID | Rule | Test | Status | Milestone. The path is the first backticked text, before "::".
tick = chr(96)  # backtick, built here so the shell never sees it in this heredoc
for req_id, cells in spec_rows:
    if len(cells) < 4 or cells[3].strip(tick + "* ").lower() not in ("exists", "change"):
        continue
    span = re.search(tick + "([^" + tick + "]*)" + tick, cells[2])
    path = span.group(1).split("::", 1)[0].strip() if span else ""
    if not path or not os.path.isfile(os.path.join(root, path)):
        print("FAIL: SPEC row %s: test file %s not found" % (req_id, path or "(none)"))
PY
)"
py_status=$?
if [ "$py_status" -ne 0 ]; then
	fail "python checker crashed (exit $py_status)"
fi
if [ -n "$py_out" ]; then
	while IFS= read -r line; do
		printf '%s\n' "$line"
		failures=$((failures + 1))
	done <<<"$py_out"
fi

# --- Check 4: credit-cap stop rule ---------------------------------------------------
phrase="stop at the credit cap"
for f in docs/ASSETS.md docs/prompts/20-art.md; do
	if [ -f "$f" ]; then
		grep -qF -- "$phrase" "$f" || fail "$f lacks the phrase \"$phrase\""
	else
		fail "$f missing, cannot check phrase \"$phrase\""
	fi
done

if [ "$failures" -ne 0 ]; then
	exit 1
fi
echo "PASS"
