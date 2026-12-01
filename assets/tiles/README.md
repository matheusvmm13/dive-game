# Trench tile atlas

`trench_tiles.png` is a 4 x 4 atlas of 64 x 64 px square tiles with rounded corners.
`trench_tileset.tres` wraps it as a `TileSet` (atlas source id `0`). Both the
Lesson 1 `PlayColumn` and, later, free-play `Main` share this one TileSet.

The PNG is a **placeholder**: replace it with final art at the same size and
layout and nothing in code changes. The IDs below are fixed; add new tiles in
free slots / new rows and never renumber (`src/ui/presenters/TrenchTileset.gd`
mirrors this table).

| Atlas coords | Kind          | Used for                          |
|--------------|---------------|-----------------------------------|
| (0, 0)       `SAND`        | Empty Sand                        |
| (1, 0)       `WATER`       | open water / path (reserved)      |
| (2, 0)       `STONE`       | rock (reserved)                   |
| (3, 0)       `SUB_BERTH`   | Row 0 Submarine berth             |
| (0, 1)       `RELIC_1`     | 1-dot Mystery Treasure            |
| (1, 1)       `RELIC_2`     | 2-dot Mystery Treasure            |
| (2, 1)       `RELIC_3`     | 3-dot Mystery Treasure            |
| (3, 1)       `RUIN_STACK`  | Abyssal Ruin Stack                |
| (0, 2)       `CORAL`       | Brittle Coral                     |
| (1, 2)       `VENT`        | Thermal Vent                      |
| (2, 2)       `CURRENT_DOWN`| Ocean Current (down)              |
| (3, 2)       `CURRENT_UP`  | Ocean Current (up)                |
| (0, 3)       `WALL_ROCK`   | decorative terrain beside the path|
| (1, 3)       `WALL_MOSS`   | decorative terrain (mossy)        |
| (2, 3)       `WALL_SAND`   | decorative terrain (sandy)        |
| (3, 3)       `WALL_DEEP`   | decorative terrain (deep block)   |

Regenerate the placeholder with `python3 scripts/gen_trench_tiles.py` (numpy only).
Tiles are drawn with nearest filtering.
