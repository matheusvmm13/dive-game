class_name TrenchLayout
extends RefCounted

## What each tile shows, derived from the dive. The trench is one column, so a
## tile's row is its depth. No drawing here, so it is testable without a scene.


class Cell:
	var tile: TrenchTile
	var depth: int
	## Dot Level of the treasure here (shown even face-down); 0 when none.
	var dots: int = 0
	## Exact points, shown once Sonar revealed the tile or a stack/dropped loot is face-up.
	var points: int = -1
	var treasure_count: int = 0
	var is_stack: bool = false
	var is_sand: bool = false
	var has_coral: bool = false
	var has_vent: bool = false
	var current_dir: int = 0

	func _init(tile_ref: TrenchTile, tile_depth: int) -> void:
		tile = tile_ref
		depth = tile_depth
		is_stack = tile.is_ruin_stack
		is_sand = tile.is_empty_sand()
		has_coral = tile.has_coral
		has_vent = tile.has_vent
		current_dir = tile.current_dir
		treasure_count = tile.treasures.size()
		dots = tile.highest_dots()
		if tile.revealed and not tile.treasures.is_empty():
			points = 0
			for treasure in tile.treasures:
				points += treasure.points


static func cells(dive: TurnResolver) -> Array[Cell]:
	var found: Array[Cell] = []
	for depth in range(1, dive.trench.length() + 1):
		found.append(Cell.new(dive.trench.tile_at(depth), depth))
	return found


## Submarine row plus every tile.
static func total_rows(dive: TurnResolver) -> int:
	return dive.trench.length() + 1


## Top visible row: keeps the player about a third of the way down the view
## and never scrolls past either end of the trench.
static func first_visible_row(player_depth: int, visible_rows: int, total: int) -> int:
	var top := player_depth - floori(visible_rows / 3.0)
	return clampi(top, 0, maxi(0, total - visible_rows))
