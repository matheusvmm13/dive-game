@tool
class_name TrenchTileset
extends RefCounted

## Fixed IDs of the shared trench TileSet (assets/tiles/trench_tileset.tres). The
## table is documented in assets/tiles/README.md; add kinds, never renumber.

const TILESET_PATH := "res://assets/tiles/trench_tileset.tres"
const SOURCE_ID := 0
const TILE_PX := 64

enum Kind {
	SAND,
	WATER,
	STONE,
	SUB_BERTH,
	RELIC_1,
	RELIC_2,
	RELIC_3,
	RUIN_STACK,
	CORAL,
	VENT,
	CURRENT_DOWN,
	CURRENT_UP,
	WALL_ROCK,
	WALL_MOSS,
	WALL_SAND,
	WALL_DEEP,
}

const ATLAS := {
	Kind.SAND: Vector2i(0, 0),
	Kind.WATER: Vector2i(1, 0),
	Kind.STONE: Vector2i(2, 0),
	Kind.SUB_BERTH: Vector2i(3, 0),
	Kind.RELIC_1: Vector2i(0, 1),
	Kind.RELIC_2: Vector2i(1, 1),
	Kind.RELIC_3: Vector2i(2, 1),
	Kind.RUIN_STACK: Vector2i(3, 1),
	Kind.CORAL: Vector2i(0, 2),
	Kind.VENT: Vector2i(1, 2),
	Kind.CURRENT_DOWN: Vector2i(2, 2),
	Kind.CURRENT_UP: Vector2i(3, 2),
	Kind.WALL_ROCK: Vector2i(0, 3),
	Kind.WALL_MOSS: Vector2i(1, 3),
	Kind.WALL_SAND: Vector2i(2, 3),
	Kind.WALL_DEEP: Vector2i(3, 3),
}

## Decorative, non-interactive terrain that frames the swim path.
const WALL_KINDS: Array[int] = [Kind.WALL_ROCK, Kind.WALL_MOSS, Kind.WALL_SAND, Kind.WALL_DEEP]


static func load_tileset() -> TileSet:
	return load(TILESET_PATH) as TileSet


static func atlas_coords(kind: int) -> Vector2i:
	return ATLAS[kind]


## The Kind painted with these atlas coordinates, or -1 for an unknown tile.
static func kind_at_atlas(coords: Vector2i) -> int:
	for kind in ATLAS:
		if ATLAS[kind] == coords:
			return kind
	return -1


static func region(kind: int) -> Rect2:
	var coords: Vector2i = ATLAS[kind]
	return Rect2(Vector2(coords * TILE_PX), Vector2(TILE_PX, TILE_PX))


## Row 0 is always the Submarine berth; otherwise the tile's most notable feature wins.
static func kind_for(cell: TrenchLayout.Cell) -> int:
	if cell.row <= 0:
		return Kind.SUB_BERTH
	if cell.is_stack:
		return Kind.RUIN_STACK
	if cell.has_coral:
		return Kind.CORAL
	if cell.has_vent:
		return Kind.VENT
	if cell.current_dir != 0:
		return Kind.CURRENT_DOWN if cell.current_dir == Direction.DOWN else Kind.CURRENT_UP
	if cell.dots >= 3:
		return Kind.RELIC_3
	if cell.dots == 2:
		return Kind.RELIC_2
	if cell.dots == 1:
		return Kind.RELIC_1
	return Kind.SAND
