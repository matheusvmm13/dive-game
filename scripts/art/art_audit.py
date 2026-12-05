"""Check derived sprite names, folders, sizes and alpha. --registry checks section 11."""

import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
SPRITES = os.path.join(ROOT, "assets", "sprites")
REGISTRY = os.path.join(ROOT, "docs", "ASSET_REGISTRY.md")

FOLDERS = {
    "char": "characters",
    "ledge": "ledges",
    "wall": "walls",
    "tileset": "tilesets",
    "relic": "relics",
    "card": "cards",
    "tool": "tools",
    "glyph": "glyphs",
    "ui": "ui",
    "slot": "ui",
    "prop": "props",
    "sub": "props",
    "fx": "fx",
    "fish": "fish",
    "backdrop": "backdrops",
    "room": "backdrops",
}

NAME = re.compile(r"^[a-z0-9_]+$")
SIZE = re.compile(r"_(\d+)x(\d+)$|_(\d+)$")


def derived_pngs():
    if not os.path.isdir(SPRITES):
        return
    for folder, _dirs, files in os.walk(SPRITES):
        for name in sorted(files):
            path = os.path.join(folder, name)
            if name.lower().endswith(".png") and not png_io.is_pack(path):
                yield path


def expected_size(stem):
    match = SIZE.search(stem)
    if not match:
        return None
    if match.group(1):
        return int(match.group(1)), int(match.group(2))
    edge = int(match.group(3))
    return edge, edge


def registry_files():
    text = open(REGISTRY, encoding="utf-8").read()
    start = text.find("## 11.")
    block = text[start:] if start >= 0 else ""
    found = set()
    for line in block.splitlines():
        if not line.startswith("|") or line.startswith("| File") or ":---" in line:
            continue
        cells = [cell.strip().strip("`") for cell in line.strip().strip("|").split("|")]
        if cells and cells[0].endswith(".png"):
            found.add(cells[0])
    return found


def main(argv):
    registry = "--registry" in argv
    rows = registry_files() if registry else set()
    failures = []
    seen = set()
    for path in derived_pngs():
        rel = os.path.relpath(path, ROOT).replace("\\", "/")
        name = os.path.basename(path)
        stem = name[:-4]
        seen.add(rel)
        if not NAME.match(stem):
            failures.append("%s name is not lower-case ascii, digits and underscores" % rel)
        prefix = stem.split("_", 1)[0]
        folder = FOLDERS.get(prefix)
        parent = os.path.basename(os.path.dirname(path))
        if folder is None or parent != folder:
            failures.append("%s folder does not match its prefix" % rel)
        size = expected_size(stem)
        try:
            width, height, rgba = png_io.read_png(path)
        except (OSError, ValueError) as error:
            failures.append("%s unreadable: %s" % (rel, error))
            continue
        if size is None or (width, height) != size:
            failures.append("%s size is %dx%d" % (rel, width, height))
        for i in range(3, len(rgba), 4):
            if rgba[i] not in (0, 255):
                failures.append("%s has partial alpha" % rel)
                break
        if registry and rel not in rows:
            failures.append("%s has no row in ASSET_REGISTRY section 11" % rel)
    if registry:
        for row in sorted(rows):
            if row not in seen:
                failures.append("registry row has no file: %s" % row)
    for line in failures:
        print(line)
    if not failures:
        print("art audit: %d derived sprite(s) checked" % len(seen))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
