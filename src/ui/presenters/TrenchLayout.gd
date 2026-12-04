class_name TrenchLayout
extends RefCounted

## What each tile shows, derived from the dive. A tile's row is its depth; the two
## lanes of a fork are drawn side by side in the LEFT and RIGHT columns. No drawing here, so it is testable without a scene.


const LEFT := 0
const CENTRE := 1
const RIGHT := 2


class Cell:
	var tile: TrenchTile
	var depth: int
	## Row it is drawn on; differs from `depth` below a fork whose lane in use is the shorter one.
	var row: int
	## LEFT / RIGHT for a fork lane, CENTRE for a plain tile.
	var column: int = CENTRE
	var fork_index: int = -1
	var lane: int = -1
	## False for the fork lane the diver is not on.
	var on_route: bool = true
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
	var has_cable_snag: bool = false
	var has_toxic_pocket: bool = false
	var has_sealed_case: bool = false
	var has_silt_cloud: bool = false
	## True once the tier is shown (Sonar, failed Salvage, pick-up, Lost Loot).
	var revealed: bool = false

	func _init(tile_ref: TrenchTile, tile_depth: int) -> void:
		tile = tile_ref
		depth = tile_depth
		is_stack = tile.is_lost_loot
		is_sand = tile.is_empty_sand()
		has_coral = tile.has_coral
		has_vent = tile.has_vent
		current_dir = tile.current_dir
		has_cable_snag = tile.has_cable_snag
		has_toxic_pocket = tile.has_toxic_pocket
		has_sealed_case = tile.has_sealed_case
		has_silt_cloud = tile.has_silt_cloud
		revealed = tile.revealed or tile.is_lost_loot
		treasure_count = tile.treasures.size()
		dots = tile.highest_dots()
		if tile.revealed and not tile.treasures.is_empty():
			points = 0
			for treasure in tile.treasures:
				points += treasure.points


static func cells(dive: TurnResolver) -> Array[Cell]:
	var found: Array[Cell] = []
	for placement in dive.trench.placements():
		var cell := Cell.new(placement.tile, placement.depth)
		cell.row = placement.row
		cell.fork_index = placement.fork_index
		cell.lane = placement.lane
		cell.on_route = placement.on_route
		if placement.lane == 0:
			cell.column = LEFT
		elif placement.lane == 1:
			cell.column = RIGHT
		found.append(cell)
	return found


## Submarine row plus the deepest row of any lane.
static func total_rows(dive: TurnResolver) -> int:
	var deepest := 0
	for placement in dive.trench.placements():
		deepest = maxi(deepest, placement.row)
	return deepest + 1


## Depth of the route tile drawn at `row` in `column` (a plain row answers to any
## column), or -1 when nothing on the route is there.
static func depth_at(dive: TurnResolver, row: int, column: int) -> int:
	for cell in cells(dive):
		if cell.row == row and cell.on_route and (cell.column == CENTRE or cell.column == column or column == CENTRE):
			return cell.depth
	return -1


## Top visible row: keeps the player about a third of the way down the view
## and never scrolls past either end of the trench.
static func first_visible_row(player_depth: int, visible_rows: int, total: int) -> int:
	var top := player_depth - floori(visible_rows / 3.0)
	return clampi(top, 0, maxi(0, total - visible_rows))
