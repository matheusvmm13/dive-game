# Authored levels

A level is a scene with two `TileMapLayer`s on the shared `assets/tiles/trench_tileset.tres`
and a `LevelData` resource for everything that is not a tile.

| Piece | What it holds |
|---|---|
| `Path` layer | The swim shaft: column x = 0, row y = 1 is the first tile below the submarine, rows must be contiguous. Sand, relics (1-3 dots), coral, vent, current. Row 0 (submarine) is ignored. |
| `Walls` layer | Terrain beside the shaft (any column except 0), `WALL_*` tiles only. A row with nothing painted keeps the noise fallback. |
| `LevelData` (`.tres`) | Title, dives, quota, belt preset, backdrop layers (far / water / midground / seabed plus any number of extra layers). |

Files:

- `lesson_1.tscn` + `lesson_1.tres`: the level the game plays as Lesson 1.
- `sample_level.tres`: the data behind `tools/LevelPaint.tscn`, the scratch scene to paint in.

A coral stage is a vertical shaft with reef imagery as backdrop layers; the shaft itself is
never wider than one column.

`src/ui/presenters/LevelReader.gd` converts the painted layers (atlas coordinates via
`TrenchTileset.ATLAS`) to `LevelData`, which builds the `TrenchGraph` and `LevelConfig`.
Run a level scene with F6, or `godot --path . -- --level=res://tools/LevelPaint.tscn`.
