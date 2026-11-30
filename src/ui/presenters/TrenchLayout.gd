class_name TrenchLayout
extends RefCounted

## Where each tile is drawn and what it shows, derived from the dive. Single-file
## rows use the centre column; a fork's lanes use the left and right columns at
## their own depths. No drawing here, so it is testable without a scene.

const LEFT_LANE := 0
const CENTRE := 1
const RIGHT_LANE := 2

const VENT_NONE := 0
const VENT_ACTIVE := 1
const VENT_DORMANT := 2


class Cell:
	var tile: TrenchTile
	var depth: int
	var column: int
	var flat_index: int
	## Treasures not yet revealed by Sonar ("?").
	var hidden_loot: int = 0
	## Tiers of treasure lying face-up here.
	var visible_tiers: Array[int] = []
	var is_stack: bool = false
	var is_sand: bool = false
	var current_dir: int = 0
	var current_strength: int = 0
	var vent: int = VENT_NONE
	var has_cache: bool = false

	func _init(tile_ref: TrenchTile, tile_depth: int, tile_column: int, index: int) -> void:
		tile = tile_ref
		depth = tile_depth
		column = tile_column
		flat_index = index
		is_stack = tile.is_ruin_stack
		is_sand = tile.empty_sand and tile.treasures.is_empty()
		current_dir = tile.current_dir
		current_strength = tile.current_strength
		has_cache = tile.has_gadget_cache
		if tile.has_vent:
			vent = VENT_DORMANT if tile.vent_dormant else VENT_ACTIVE
		if tile.is_unrevealed_mystery():
			hidden_loot = tile.treasures.size()
		else:
			for treasure in tile.treasures:
				visible_tiers.append(treasure.tier)


static func cells(dive: TurnResolver) -> Array[Cell]:
	var flat := dive.trench.flat_tiles()
	var found: Array[Cell] = []
	for entry in dive.trench.all_tiles(dive.lane_choices):
		found.append(Cell.new(entry.tile, entry.depth, _column_of(entry.lane), flat.find(entry.tile)))
	return found


## Submarine row plus the deepest tile on the current route.
static func total_rows(dive: TurnResolver) -> int:
	var deepest := 0
	for entry in dive.trench.all_tiles(dive.lane_choices):
		deepest = maxi(deepest, entry.depth)
	return deepest + 1


static func player_column(dive: TurnResolver) -> int:
	var here := dive.current_tile()
	for entry in dive.trench.all_tiles(dive.lane_choices):
		if entry.tile == here:
			return _column_of(entry.lane)
	return CENTRE


## Top visible row: keeps the player about a third of the way down the view
## and never scrolls past either end of the trench.
static func first_visible_row(player_depth: int, visible_rows: int, total: int) -> int:
	var top := player_depth - floori(visible_rows / 3.0)
	return clampi(top, 0, maxi(0, total - visible_rows))


static func _column_of(lane: int) -> int:
	match lane:
		ForkBlock.LEFT:
			return LEFT_LANE
		ForkBlock.RIGHT:
			return RIGHT_LANE
	return CENTRE
