"""Level authoring: pack the game's tile art into ONE tileset PNG for the Sprite Fusion tilemap editor.

Standard library only. Costs no credits. Run from the repository root:

  python3 -I scripts/art/pack_tileset.py            write the sheet, the index and the README
  python3 -I scripts/art/pack_tileset.py --check    fail when a written file differs from a fresh build

Why 64 px. The ledges are 64x64 (docs/ART_BIBLE.md section 6). Sprite Fusion slices the sheet by the
project tile size, so tile size 64 keeps every pixel as drawn (no resampling, palette lock still holds).
The sheet is 8 x 8 tiles = 512 x 512, a multiple of 64 in both directions.

The layout is append-only. Sprite Fusion keeps tile references and attributes when you "Update tileset"
with an image of the same size, so a new tile goes in a free cell and no cell is ever renumbered.
Tile id = row * COLUMNS + column, counted left to right, top to bottom (the id of the Sprite Fusion JSON export).

Writes:
  assets/sprites/tilesets/tileset_trench_512x512.png
  assets/sprites/tilesets/tileset_trench_index.json   (the index map that src/data/ChunkImport.gd reads)
  assets/sprites/tilesets/README.md                   (the same index as a table)
"""

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402
import ledge_kit  # noqa: E402
from draw_kit import Img  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
LEDGES = os.path.join(ROOT, "assets", "sprites", "ledges")
OUT_DIR = os.path.join(ROOT, "assets", "sprites", "tilesets")
SHEET_NAME = "tileset_trench_512x512.png"
INDEX_NAME = "tileset_trench_index.json"
README_NAME = "README.md"

TILE = 64
COLUMNS = 8
ROWS = 8
STRATA = ("shallows", "streets", "tunnels", "foundations", "vault")

# kind -> what the tile means to the game. `chunk` is the ChunkTemplate symbol (src/core/ChunkTemplate.gd);
# an empty string means a chunk cannot contain it. `core` names the TrenchTile the symbol builds.
KINDS = {
    "sand": {
        "chunk": ".", "core": "TrenchTile.sand()",
        "note": "Empty Sand. Costs 1 movement. Vanishes between dives.",
    },
    "relic": {
        "chunk": "1-5", "core": "TrenchTile.mystery(RelicSource.roll_treasure(zone, rng))",
        "note": "Mystery relic slot. The chunk digit 1-5 is the author's intent only; the zone odds roll the tier (DECISIONS 0002).",
    },
    "coral": {
        "chunk": "c", "core": "TrenchTile.coral()",
        "note": "Brittle Coral. Blocks until smashed (+1 movement), then Empty Sand.",
    },
    "vent": {
        "chunk": "v", "core": "TrenchTile.vent()",
        "note": "Thermal Vent. +2 O2 on crossing or stopping, +1 weight next turn.",
    },
    "current_down": {
        "chunk": ">", "core": "TrenchTile.current(Direction.DOWN)",
        "note": "Ocean Current pushing the diver 1 tile down (DECISIONS 0005).",
    },
    "current_up": {
        "chunk": "<", "core": "TrenchTile.current(Direction.UP)",
        "note": "Ocean Current pushing the diver 1 tile up (DECISIONS 0005).",
    },
    "cable_snag": {
        "chunk": "", "core": "TrenchTile.cable_snag()",
        "note": "Preview only. Placed by the stratum on Empty Sand in zones B-D (DECISIONS 0007). A chunk cannot hold it.",
    },
    "toxic_pocket": {
        "chunk": "", "core": "TrenchTile.toxic_pocket()",
        "note": "Preview only. Placed by the stratum on Empty Sand in zones B-D (DECISIONS 0007). A chunk cannot hold it.",
    },
    "sealed_case": {
        "chunk": "", "core": "TrenchTile.sealed_case()",
        "note": "Preview only. No generator places it yet. A chunk cannot hold it.",
    },
    "silt_cloud": {
        "chunk": "", "core": "TrenchTile.silt_cloud(treasure)",
        "note": "Preview only. Placed by the stratum over relic tiles in zones B-C (DECISIONS 0007). A chunk cannot hold it.",
    },
    "lost_loot": {
        "chunk": "", "core": "TrenchTile.lost_loot(loot)",
        "note": "Preview only. Made by a blackout on the bottom tile. Never authored.",
    },
    "revealed_relic": {
        "chunk": "", "core": "TrenchTile.mystery(...) with revealed = true",
        "note": "Preview only. Runtime state after a Sonar read. Never authored.",
    },
    "fork_marker": {
        "chunk": "", "core": "TrenchGraph.add_fork(left, right)",
        "note": "Preview only. A fork is two lanes (left and right columns), not a tile. Use it as a visual note on a decor layer.",
    },
}

AUTHORABLE_IN_CHUNK = [kind for kind, info in KINDS.items() if info["chunk"]]


def symbol_of(cell):
    """The ChunkTemplate symbol of a cell: the pip count for a relic tile, else the kind's symbol."""
    if "dots" in cell:
        return str(cell["dots"])
    return KINDS[cell["kind"]]["chunk"]


def ledge(stem, stratum):
    suffix = "" if stratum == "shallows" else "_" + stratum
    return os.path.join(LEDGES, "ledge_%s%s_64.png" % (stem, suffix))


ARROW_DOWN = (
    "..###..",
    "..###..",
    "..###..",
    "..###..",
    "#######",
    ".#####.",
    "..###..",
    "...#...",
)


def arrow(rows, fill, ink):
    """A shaft arrow from a text map, with a one pixel ink outline. Returns an Img one pixel larger on each side."""
    height = len(rows)
    width = len(rows[0])
    img = Img(width + 2, height + 2)
    solid = {(x, y) for y, row in enumerate(rows) for x, mark in enumerate(row) if mark == "#"}
    for x, y in solid:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            if (x + dx, y + dy) not in solid:
                img.put(x + dx + 1, y + dy + 1, ink)
    for x, y in solid:
        img.put(x + 1, y + 1, fill)
    return img


def current_tile(stratum, down, fill, ink):
    """The Ocean Current ledge silhouette with a vertical arrow instead of the flow lines (the game draws the push direction elsewhere)."""
    img = Img(64, 64)
    ledge_kit.base(img, x0=2, x1=40, yt=20, face=10, slope=-0.5, seed=13, jag=2)
    ledge_kit.outline(img)
    ledge_kit.glyph_for(img, "current", y=34)
    rows = ARROW_DOWN if down else tuple(reversed(ARROW_DOWN))
    ledge_kit.paste(img, arrow(rows, fill, ink), 25, 32)
    if stratum != "shallows":
        ramp = [ledge_kit.NAMED[name] for name in png_io.read_ramps()[stratum]]
        mapping = {ledge_kit.BODY_KEYS[i]: ramp[i] for i in range(4)}
        for y in range(img.h):
            for x in range(img.w):
                if ledge_kit.opaque(img, x, y) and ledge_kit.get(img, x, y) in mapping:
                    img.put(x, y, mapping[ledge_kit.get(img, x, y)])
    return img


def with_pips(base_path, count, ink, gold):
    """Gold pips along the lower edge of the hidden-relic ledge, on a one-pixel ink strip (as the revealed relic)."""
    tile = ledge_kit.load(base_path)
    width = count * 6 - 2
    x0 = 34 - width // 2
    tile.rect(x0 - 1, 53, width + 2, 6, ink)
    for k in range(count):
        tile.rect(x0 + k * 6, 54, 4, 4, gold)
    return tile


def build_layout(palette):
    """List of dicts: id, row, column, key, kind, stratum, source, make() -> Img."""
    ink = palette["ink"]
    gold = palette["gold"]
    cells = []

    def add(row, column, key, kind, stratum, source, make, extra=None):
        entry = {"row": row, "column": column, "id": row * COLUMNS + column, "key": key, "kind": kind,
                 "stratum": stratum, "source": source, "make": make}
        entry.update(extra or {})
        cells.append(entry)

    def rel(path):
        return os.path.relpath(path, ROOT).replace("\\", "/")

    families = (("sand", 0, "empty_sand"), ("coral", 2, "brittle_coral"), ("vent", 3, "thermal_vent"))
    for kind, row, stem in families:
        for column, stratum in enumerate(STRATA):
            path = ledge(stem, stratum)
            add(row, column, "%s_%s" % (kind, stratum), kind, stratum, rel(path), lambda p=path: ledge_kit.load(p))

    hidden = ledge("hidden_relic", "shallows")
    for column in range(5):
        dots = column + 1
        add(1, column, "relic_%d" % dots, "relic", "shallows", rel(hidden) + " + %d gold pips (script)" % dots,
            lambda n=dots: with_pips(hidden, n, ink, gold), {"dots": dots})

    fill = palette["parchment"]
    for kind, row, down in (("current_down", 4, True), ("current_up", 5, False)):
        for column, stratum in enumerate(STRATA):
            add(row, column, "%s_%s" % (kind, stratum), kind, stratum,
                "scripts/art/ledge_kit.py base (Ocean Current silhouette, stratum ramp) + %s arrow (script)" % ("down" if down else "up"),
                lambda s_=stratum, d=down: current_tile(s_, d, fill, ink))

    previews = (("cable_snag", "cable_snag"), ("toxic_pocket", "toxic_pocket"), ("sealed_case", "sealed_case"),
                ("silt_cloud", "silt_cloud"), ("lost_loot", "lost_loot"), ("revealed_relic", "revealed_relic"),
                ("fork_marker", "fork"))
    for column, (kind, stem) in enumerate(previews):
        path = ledge(stem, "shallows")
        add(6, column, kind, kind, "shallows", rel(path), lambda p=path: ledge_kit.load(p))
    return cells


def render(cells):
    width = COLUMNS * TILE
    height = ROWS * TILE
    sheet = bytearray(width * height * 4)
    for cell in cells:
        tile = cell["make"]()
        if (tile.w, tile.h) != (TILE, TILE):
            raise ValueError("%s is %dx%d, expected %dx%d" % (cell["key"], tile.w, tile.h, TILE, TILE))
        for y in range(TILE):
            dst = ((cell["row"] * TILE + y) * width + cell["column"] * TILE) * 4
            sheet[dst:dst + TILE * 4] = tile.px[y * TILE * 4:(y + 1) * TILE * 4]
    return width, height, bytes(sheet)


def index_document(cells):
    tiles = []
    for cell in sorted(cells, key=lambda c: c["id"]):
        info = KINDS[cell["kind"]]
        symbol = symbol_of(cell)
        attributes = {"kind": cell["kind"], "authorable": bool(symbol)}
        if symbol:
            attributes["chunk"] = symbol
        tile = {
            "id": cell["id"], "column": cell["column"], "row": cell["row"], "key": cell["key"],
            "kind": cell["kind"], "stratum": cell["stratum"], "authorable_in_chunk": bool(symbol),
            "chunk_symbol": symbol, "core": info["core"], "source": cell["source"],
            "attributes": attributes,
        }
        if "dots" in cell:
            tile["dots"] = cell["dots"]
        tiles.append(tile)
    return {
        "tile_size": TILE,
        "columns": COLUMNS,
        "rows": ROWS,
        "width": COLUMNS * TILE,
        "height": ROWS * TILE,
        "id_rule": "id = row * columns + column, left to right, top to bottom (Sprite Fusion JSON tile id)",
        "layers": {"path": "the layer that the chunk importer reads; every other layer is ignored"},
        "lanes": {"left": 0, "center": 1, "right": 2},
        "kinds": KINDS,
        "tiles": tiles,
    }


def readme_text(cells):
    lines = [
        "# Trench tileset for the Sprite Fusion editor",
        "",
        "Generated by `python3 -I scripts/art/pack_tileset.py`. Do not edit by hand: change the script and run it again.",
        "",
        "- File: `%s`, %d x %d px, tile size **%d**, %d columns x %d rows (%d cells, %d used)." % (
            SHEET_NAME, COLUMNS * TILE, ROWS * TILE, TILE, COLUMNS, ROWS, COLUMNS * ROWS, len(cells)),
        "- Tile id = `row * %d + column` (Sprite Fusion JSON counts left to right, top to bottom, from 0)." % COLUMNS,
        "- The art is the game's own ledges (`assets/sprites/ledges/`), copied pixel for pixel. Two families are script art on the same ledge base: the vertical currents (an arrow replaces the sideways flow lines, so the push direction reads in the editor) and the five relic tiles (gold pips 1-5, Shallows palette only; in the game the tier stays hidden).",
        "- The five columns of the sand, coral, vent and current rows are the same tile in the five stratum palettes (Shallows, Streets, Tunnels, Foundations, Vault). Pick any column: the importer reads the kind, not the colour.",
        "- Append only. Put a new tile in a free cell. Never move a tile: Sprite Fusion \"Update tileset\" keeps tile references only when the image size stays 512 x 512.",
        "- Index as data: `%s` (read by `src/data/ChunkImport.gd`). Proposal and how-to: `docs/proposals/level-authoring.md`." % INDEX_NAME,
        "",
        "## Tile index",
        "",
        "Suggested Sprite Fusion attributes (per-tile mode, optional): `kind` (string), `authorable` (boolean), `chunk` (string). The importer does not need them; it maps the tile id.",
        "",
        "| Id | Col,Row | Key | Kind | Chunk symbol | Source |",
        "| -: | :-: | :--- | :--- | :-: | :--- |",
    ]
    for cell in sorted(cells, key=lambda c: c["id"]):
        symbol = symbol_of(cell)
        lines.append("| %d | %d,%d | `%s` | `%s` | %s | `%s` |" % (
            cell["id"], cell["column"], cell["row"], cell["key"], cell["kind"],
            "`%s`" % symbol if symbol else "none", cell["source"]))
    free = [i for i in range(COLUMNS * ROWS) if i not in {c["id"] for c in cells}]
    lines += ["", "Free cells (ids): %s." % ", ".join(str(i) for i in free), "", "## Kinds", "",
              "| Kind | Chunk symbol | Builds | Note |", "| :--- | :-: | :--- | :--- |"]
    for kind, info in KINDS.items():
        lines.append("| `%s` | %s | `%s` | %s |" % (kind, "`%s`" % info["chunk"] if info["chunk"] else "none", info["core"], info["note"]))
    return "\n".join(lines) + "\n"


def main(argv):
    palette = {name: (r, g, b) for name, r, g, b in png_io.read_palette()}
    cells = build_layout(palette)
    ids = [cell["id"] for cell in cells]
    if len(ids) != len(set(ids)):
        raise ValueError("two tiles share a cell")
    width, height, rgba = render(cells)
    if width % TILE or height % TILE:
        raise ValueError("sheet size is not a multiple of the tile size")
    index_text = json.dumps(index_document(cells), indent=1) + "\n"
    readme = readme_text(cells)
    sheet_path = os.path.join(OUT_DIR, SHEET_NAME)
    index_path = os.path.join(OUT_DIR, INDEX_NAME)
    readme_path = os.path.join(OUT_DIR, README_NAME)
    if "--check" in argv:
        bad = []
        try:
            old = png_io.read_png(sheet_path)
            if old[0] != width or old[1] != height or bytes(old[2]) != rgba:
                bad.append(SHEET_NAME)
        except (OSError, ValueError):
            bad.append(SHEET_NAME)
        for path, text in ((index_path, index_text), (readme_path, readme)):
            try:
                if open(path, encoding="utf-8").read() != text:
                    bad.append(os.path.basename(path))
            except OSError:
                bad.append(os.path.basename(path))
        for name in bad:
            print("stale or missing: assets/sprites/tilesets/%s (run python3 -I scripts/art/pack_tileset.py)" % name)
        if not bad:
            print("pack_tileset: %d tiles, %dx%d, files are current" % (len(cells), width, height))
        return 1 if bad else 0
    os.makedirs(OUT_DIR, exist_ok=True)
    png_io.write_png(sheet_path, width, height, rgba)
    with open(index_path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(index_text)
    with open(readme_path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(readme)
    print("pack_tileset: %d tiles, %dx%d, tile size %d -> assets/sprites/tilesets/" % (len(cells), width, height, TILE))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
