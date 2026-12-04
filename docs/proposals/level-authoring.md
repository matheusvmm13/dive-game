# Proposal: drawing levels in the Sprite Fusion tilemap editor

Status: proposal plus a small prototype, written on branch `level-authoring` (off `main`, 2026-12-04). Nothing here is wired into the game and no gameplay changed. The owner decides what to adopt. Side work: it does not belong to a milestone, and M5 (`m5-ui`) is not touched.

## 1. Short answer

- You can draw **chunks** (the hand-authored pieces that the seeded generator stitches) and, with more work, **tutorial lessons**. You cannot draw a whole trench: the locked rules make every trench a seeded stitch of chunks, so a drawn map is a content file, not a level.
- The drawing aid is `assets/sprites/tilesets/tileset_trench_512x512.png`, the game's own ledges packed into one 64 px tile sheet (section 3).
- The route that fits the rules and costs least: **Sprite Fusion JSON export (`map.json`) to a `ChunkDef` `.tres` plus one catalog line**, checked by a validator. A prototype of that importer exists, with tests (section 6).
- Recommended first step (section 7): draw one chunk, run the CLI on its `map.json`, read the report, then decide whether the route is worth a second chunk.

## 2. How a level and a chunk are represented today

| Thing | Where | Shape |
| :--- | :--- | :--- |
| Trench | `TrenchGraph` (`src/core`) | A list of `TrenchTile`s, one per depth, plus fork parts (two equal lanes). One vertical shaft. |
| Tile kinds in a generated trench | `TrenchTile` | Empty Sand, Mystery relic, Brittle Coral, Thermal Vent, Ocean Current (up or down, push 1), plus Cable Snag, Toxic Pocket, Sealed Case, Silt Cloud (stratum hazards, DECISIONS 0007) and Lost Loot (blackout drop). |
| Chunk | `ChunkTemplate` (core), `ChunkDef` (data), `assets/data/chunks/*.tres` | `id`, `title`, `zone` (a-d), `tag`, `height`, `parts`. `parts` is a list of strings; a string is one tile per character, top to bottom; `left|right` is a fork part of two equal lanes. Symbols: `.` sand, `1`-`5` relic slot, `c` coral, `v` vent, `>` current down, `<` current up. |
| Tier digit | GDD 5.7 | Ignored. Zone odds roll every relic tier (DECISIONS 0002). The digit is only the author's intent. |
| Chunk size | `ChunkAssembler.CHUNK_HEIGHTS` | Zone A 4 rows, B 3, C 3, D 2, trimmed deep chunk (`risk_lite`) 4. One fork, in zone B only (REQ-TILE-016). |
| Pool today | `assets/data/catalog.tres` | 12 chunks: `A_ENTRY` x2, `B_FORK` x2, `B_OBS` x2, `C_RISK` x2, `C_LITE` x2, `D_JACKPOT` x2. |
| How it is drawn | `TrenchLayout`, `PlayColumn` | **Not a grid.** Each tile is a 64x64 ledge sprite (`assets/sprites/ledges/`) placed at a seeded sideways offset (-56 to +56 px) and row pitch (96-128 px). A fork is two ledges 144 px apart. The tile art is a picture of a kind, not a map cell. |
| Lessons | `TutorialCampaign`, `LevelData`, `LevelReader`, `tools/LevelPaint.tscn` | Lesson 1 is already a painted scene (two `TileMapLayer`s on the old 4x4 placeholder atlas `assets/tiles/trench_tileset.tres`). Lessons 2-4 are code. |

Sizes of the art: every ledge is 64x64 (12 kinds, 4 stratum recolours each, 4 pulse frames of the hidden relic); glyphs 16; backdrops 208x224 to 960x512; props 16-128. The ledge is the only art that a tile map needs.

## 3. The tileset

`python3 -I scripts/art/pack_tileset.py` writes three files into `assets/sprites/tilesets/`:

- `tileset_trench_512x512.png`: 8 x 8 cells of 64 px. 512 is a multiple of 64 in both directions, so Sprite Fusion accepts it at **tile size 64**.
- `tileset_trench_index.json`: the index map as data (id, column, row, kind, stratum, chunk symbol, the `TrenchTile` it builds, suggested attributes). `ChunkImport` reads it.
- `README.md`: the same index as a table, with the free cells.

Decisions:

- **Tile size 64, not 16.** The ledges are 64x64 pixel art. A 16 px sheet would need a 4x downscale, which breaks the palette lock and the look. 64 loses nothing: the sheet is 18 KB, far below the 5 MB browser export cap.
- **Append only, fixed 512x512.** Sprite Fusion keeps tile references and attributes on "Update tileset" only when the new image has the same size. 27 cells are free for later tiles; no cell moves.
- **Same art as the game.** Sand, coral, vent and the hazards are the shipped ledges, copied pixel for pixel. Two families are script art on the same base: the vertical currents (an arrow replaces the sideways flow lines, otherwise up and down look the same) and the five relic tiles (1-5 gold pips on the hidden relic, so the author's intent digit can be drawn).
- Row 6 holds **preview-only** tiles (the four hazards, Lost Loot, revealed relic, fork marker). They exist so a mock-up looks like a stratum. The importer rejects them in a chunk and says why.
- The five columns of the sand, coral, vent and current rows are stratum palettes of one tile. Pick any column.

Per-tile attribute suggestions (`kind` string, `authorable` boolean, `chunk` string) are in the index. They are optional: the importer maps the tile id, because the attribute shape of the JSON export is not documented (section 9).

## 4. What a drawn map can and cannot do

| You can | Why it is inside the locked rules |
| :--- | :--- |
| Draw a new chunk for any zone and tag (entry, fork, obstacle, risk, risk_lite, jackpot) from `.`, `1`-`5`, `c`, `v`, `>`, `<` | Same data as the 12 shipped chunks; same validation (`ChunkTemplate.is_valid`, zone height, one fork in zone B). Hand-authored chunks are the design (GDD 5.7). |
| Draw the two lanes of a fork | A fork part is two equal lanes. |
| Preview a stratum's look with hazards on a decor layer | Preview only; never read. |
| Draw a lesson (second target, section 5 option C) | Lessons are short scripted puzzles; Lesson 1 is already painted. |

| You cannot | Reason |
| :--- | :--- |
| Place a whole trench, set its length or its zone order | A seed picks the chunks (REQ-TILE-015, 017). 10, 14 and 18 tiles are fixed. |
| Draw Cable Snag, Toxic Pocket, Silt Cloud, Sealed Case, Lost Loot | The stratum places them after the stitch (DECISIONS 0007). A chunk symbol for them does not exist. |
| Choose a relic's tier | Zone odds roll it (DECISIONS 0002). The pips are intent only. |
| Control where a ledge sits sideways or how far apart rows are | `TrenchLayout` seeds both. |
| Add a mutator, a new tile effect, a wider shaft or a second fork | No mutators in the MVP; no new mechanics; one fork in zone B. |
| Add a chunk without side effects on seeds | The pool size feeds `rng.randi_range(0, n - 1)` in `ChunkAssembler._pick`, so a 13th chunk changes which chunk many seeds draw. Add chunks in one batch, before M6 balance sweeps and before any seed is pinned for a demo. |

## 5. Options for turning a drawn map into game data

| Option | Route | Effort (what changes) | Verdict |
| :--- | :--- | :--- | :--- |
| A. JSON to chunk (**recommended**) | Export Sprite Fusion JSON (`map.json`), run `ChunkImport` (RefCounted, `src/data`), get a validated `ChunkDef`, save its `.tres` in `assets/data/chunks/`, add one `ext_resource` line and one `chunks` entry to `assets/data/catalog.tres` | Done as a prototype: one data class, one CLI script, one test file. Missing for a daily workflow: the catalog edit is by hand (or one more script). | Fits rules, text diffs well, no dependency on Godot's TileSet, survives M5 deleting the legacy UI. |
| B. Godot 4 export to chunk | Export the Godot 4 zip (`Map.tscn`, one `TileMapLayer` scene per layer, `tileset.tres`); a reader walks the `path` layer cells and reads the per-tile custom data `kind` | A new `TileMapLayer` reader like `LevelReader` (Node-reading code, so presenter layer), a second TileSet resource that is not `trench_tileset.tres`, and per-tile attributes typed in by hand for every used tile. | Worse: more setup, same result, couples to scene reading. Useful only if he wants to open the map as a scene in Godot. |
| C. JSON to lesson | Same JSON, a second emitter that fills `LevelData.path_kinds` (sand, relic 1-3 dots, coral, vent, currents) | A second validator (contiguous column, lesson quota), tests, and a ruling that a lesson may come from a JSON file. Lessons 2-4 still live in `TutorialCampaign`. | Later. `tools/LevelPaint.tscn` already paints lessons inside Godot; Sprite Fusion adds little there except the nicer art. |

The map convention for A (and C): layer `path`, 3 columns wide. A plain row is one tile in the center column (1). A fork row is one tile in the left lane (0) and one in the right lane (2). Row 0 is the shallowest tile. Rows must be contiguous and as many as the zone height. Every other layer is ignored, so notes and decor are free.

## 6. The prototype that exists

Clearly inside the locked rules: it emits the existing chunk format, adds no symbol and no mechanic, and is called only by a CLI and tests.

| File | What |
| :--- | :--- |
| `scripts/art/pack_tileset.py` | Packs the sheet and writes the index and README. `--check` fails when a written file is stale. |
| `src/data/ChunkImport.gd` | `ChunkImport.import_file(path, meta)` / `import_text(text, meta)` returns a `Result` (`chunk: ChunkDef`, `errors`, `warnings`). `to_tres(def)` prints the same text as the shipped `.tres` files. `meta_from_id("B_FORK_03")` reads zone and tag from the id. |
| `scripts/import_chunk.gd` | CLI: `GODOT_MCP_RUNTIME=0 godot --headless -s scripts/import_chunk.gd -- map.json --id=B_FORK_03 --title="Name"`. Exit 0 valid, 1 invalid, 2 usage. `--out=<file.tres>` writes the text. |
| `tests/unit/data/test_chunk_import.gd` | 20 tests. The key one: all 12 shipped chunks are turned into a drawn map, imported back, and give identical `parts`, `height` and byte-identical `.tres` text. The rest cover each error message, the fork rules and that the index matches the sheet and `ChunkTemplate.SYMBOLS`. |
| `tests/fixtures/sprite_fusion/B_FORK_03.map.json` | A sample export in the documented JSON shape (a `decor` layer that is ignored and a `path` layer). |

Checks the importer runs: tile size is 64; a `path` layer exists; every tile id is in the index; no hazard, Lost Loot, revealed-relic or fork-marker tile; columns 0-2 only; no two tiles on a cell; no gap row; plain rows use only the center, fork rows both lanes; zone and tag agree (A entry, B fork or obstacle, C risk or risk_lite, D jackpot); height equals the zone height; a fork only in a `fork` chunk and a `fork` chunk has one; `ChunkTemplate.is_valid`.

Not built: the catalog edit, a lesson emitter, a "preview this chunk in the game" button.

## 7. Recommended minimal first step

1. Matheus draws **one** chunk (for example a third `B_OBS`) following section 8, exports `map.json`, runs the CLI and reads the report.
2. If the report is clear and the tile ids match, he copies the printed `.tres` into `assets/data/chunks/`, adds the two catalog lines, and runs the test suite. One chunk is enough to learn the loop.
3. Only then decide on a batch of chunks (and the seed side effect of section 4) and on option C.

The cost of stopping after step 1 is the prototype files only; none of them runs in the game.

## 8. How-to for Matheus (Sprite Fusion, browser editor)

Teaching loop, as in the teaching skill: game target, concept bridge, your editor steps, what the build does.

**Game target.** A new chunk for the seeded pool, drawn instead of typed as `".1.2"`.

**Your steps.**

1. Open <https://www.spritefusion.com/editor>. In the project panel set **Tile size = 64** (the sheet is 512x512, a multiple of 64; with another tile size the import is refused).
2. Import `assets/sprites/tilesets/tileset_trench_512x512.png` (drag it into the tileset panel). Tile ids count left to right, top to bottom from 0; `assets/sprites/tilesets/README.md` is the table. Optional: turn on the **map size overlay** at 3 wide and the zone height tall (A 4, B 3, C 3, D 2, `C_LITE` 4).
3. Add a **regular** layer and name it exactly `path` (not an autotile layer; leave **collision off**). Add any other layers you like (`notes`, `decor`): the importer ignores them. A hidden layer is not exported, so keep `path` visible.
4. Draw with the Pencil. Plain rows: one tile in the **middle column** (x = 1). Fork rows (zone B fork chunks only): one tile in the **left** column (x = 0) and one in the **right** column (x = 2) on the same row, and every fork row needs both. Row 0 at the top is the shallowest. No empty rows. Use only sand, relic, coral, vent and the two currents (ids 0 to 47, the first six rows of the sheet); the tiles from id 48 on are preview-only and are rejected. Do not use the H or V flip: the current direction is a tile, not a flip.
5. Save the project JSON (Ctrl or Cmd + S) so you can reload it. Then export **Sprite Fusion JSON** (Ctrl or Cmd + Shift + S is the quick export). Unzip `map.zip`; you need `map.json` (the `spritesheet.png` in the zip is not needed).
6. Check the first export once by hand: open `map.json` and confirm `"tileSize": 64` and that a sand tile has `"id": "0"` and a coral tile `"id": "16"`. If the ids differ, stop and tell the builder (section 9).
7. In a terminal at the repository root: `GODOT_MCP_RUNTIME=0 godot --headless -s scripts/import_chunk.gd -- /path/to/map.json --id=B_OBS_03 --title="Your Title"`. Errors say the row and the reason. Fix the map, export again.
8. On `ok:` copy the printed text (or add `--out=assets/data/chunks/B_OBS_03.tres`), then add the file to `assets/data/catalog.tres` (one `ext_resource` line and one entry of the `chunks` array, like `B_OBS_02`). Run `bash scripts/run_tests.sh`.

**What the build does.** `ChunkImport` reads the tile ids of the `path` layer, maps them through `tileset_trench_index.json` to chunk symbols, checks them with the same core rules the generator uses and prints a `ChunkDef`. Nothing is loaded by the game until you add the chunk to the catalog.

**Concept bridge (Sprite Fusion to Godot, our stack only).**

| Sprite Fusion | Godot 4 | Here |
| :--- | :--- | :--- |
| Tileset image + tile size | `TileSetAtlasSource` in a `TileSet`: texture, `texture_region_size`, one atlas coordinate per tile | Not used on route A. The legacy `assets/tiles/trench_tileset.tres` is a different 4x4 atlas for `LevelPaint`; the two are not interchangeable and no atlas id of the legacy one is renumbered. |
| Layer | one `TileMapLayer` node per layer (`Map.tscn` in the Godot export) | Route A reads the JSON layer `path`; route B would read a `TileMapLayer` named `path`. |
| Tile id (JSON) | atlas coordinates `Vector2i(col, row)`; id = row x 8 + col | Index table in `assets/sprites/tilesets/README.md`. |
| Per-tile attribute | TileSet **custom data layer** (`TileData.get_custom_data("kind")`) | Suggested in the index; only route B needs them typed in. |
| Layer collision flag | physics layer and collision polygons on the `TileSet` | Off. A chunk has no physics; movement is rules in `src/core`. |
| `map.json` | none; data you parse yourself (`JSON`, `FileAccess`) | `ChunkImport` parses it and produces a `ChunkDef` (a `Resource`, saved as `.tres`). |

## 9. Unverified and risky

- **The editor was not driven for this proposal.** The facts used come from the Sprite Fusion docs: tile size is set in the project panel; the image must be an exact multiple of it; JSON export is `map.json` plus `spritesheet.png`; the tile id is the index in the tileset "from left to right, starting at 0"; layers carry `name`, `tiles` (`id` as a string, `x`, `y`) and `collider`; hidden layers are not exported; browser export cap 5 MB. Step 6 of the how-to is the check that the id order is row-major with 8 columns.
- The JSON docs say attributes are preserved ("native attribute data") but show no example, so the importer ignores attributes. A flip flag may exist in the JSON; the importer ignores it, which would make a flipped current read as the wrong direction. The how-to says not to flip.
- If the id of the exported map counts differently (for example column-major), only `scripts/art/pack_tileset.py` (the `id` formula) and the index need to change.
- The seeds side effect of a larger pool (section 4) is real and not tested; the existing seed tests pin 12 chunks.
- The route adds a data file format the owner must keep in step with `ChunkTemplate.SYMBOLS`; the index test fails if a symbol has no tile or a tile names a symbol the core does not know.
