"""Add or replace rows in ASSET_REGISTRY section 11 and keep the table sorted by path.

  python3 -I scripts/art/registry_add.py --group ledge --type compose --origin "text" FILE [FILE ...]
  python3 -I scripts/art/registry_add.py --group ledge --type SF --from-ledger FILE [FILE ...]

--from-ledger takes the request and asset IDs from the last `generate` row of the Sprite Fusion
ledger for that file. Every file is palette-locked first; a file that fails is not added.
"""

import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402
import palette_lock  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
REGISTRY = os.path.join(ROOT, "docs", "ASSET_REGISTRY.md")
LEDGER = os.path.join(ROOT, "docs", "SPRITE_FUSION_LEDGER.md")


def ledger_origin(rel):
    found = None
    for line in open(LEDGER, encoding="utf-8"):
        if "`generate`" not in line or ("`%s`" % rel) not in line:
            continue
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if len(cells) >= 11 and cells[9] == "yes":
            found = "%s (asset %s)" % (cells[1].strip("`"), cells[5].strip("`"))
    return found


def main(argv):
    parser = argparse.ArgumentParser()
    parser.add_argument("--group", required=True)
    parser.add_argument("--type", required=True)
    parser.add_argument("--origin", default="")
    parser.add_argument("--from-ledger", action="store_true")
    parser.add_argument("files", nargs="+")
    args = parser.parse_args(argv[1:])
    allowed = {(r, g, b) for _n, r, g, b in png_io.read_palette()}
    text = open(REGISTRY, encoding="utf-8").read()
    start = text.index("## 11.")
    head, block = text[:start], text[start:]
    lines = block.split("\n")
    rows = {}
    first = None
    last = None
    for index, line in enumerate(lines):
        if line.startswith("| `assets/"):
            path = line.split("|")[1].strip().strip("`")
            rows[path] = line
            first = index if first is None else first
            last = index
    for name in args.files:
        rel = os.path.relpath(os.path.abspath(name), ROOT).replace("\\", "/")
        if palette_lock.check_file(os.path.join(ROOT, rel), allowed):
            print("palette lock fails: %s" % rel, file=sys.stderr)
            return 1
        origin = args.origin
        if args.from_ledger:
            origin = ledger_origin(rel)
            if origin is None:
                print("no accepted generate row for %s" % rel, file=sys.stderr)
                return 1
        rows[rel] = "| `%s` | %s | `%s` | %s | yes |" % (rel, args.group, args.type, origin)
    ordered = [rows[key] for key in sorted(rows)]
    lines[first:last + 1] = ordered
    open(REGISTRY, "w", encoding="utf-8").write(head + "\n".join(lines))
    print("registry rows: %d" % len(rows))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
