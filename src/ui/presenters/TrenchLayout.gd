class_name TrenchLayout
extends RefCounted

## What each tile shows, derived from the dive. A tile's row is its depth; the two
## lanes of a fork are drawn side by side in the LEFT and RIGHT columns. No drawing here, so it is testable without a scene.


const LEFT := 0
const CENTRE := 1
const RIGHT := 2

## Drawn layout (ART_BIBLE 4.2), world pixels at zoom 1. Not a rule: the core never sees it.
const OFFSET_MAX := 56
const PITCH_MIN := 96
const PITCH_MAX := 128
const FORK_GAP := 144
const SAME_SIGN_MAX := 2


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
	## The relic of the first treasure, once its identity is known (Sonar, Ping, pick-up).
	var relic_id: String = ""
	var relic_name: String = ""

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
		if not tile.treasures.is_empty() and tile.treasures[0].known_identity:
			relic_id = tile.treasures[0].relic_id
			relic_name = tile.treasures[0].relic_name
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


static func mix(seed_value: int, row: int, salt: int) -> int:
	var x := (seed_value * 73856093 + row * 19349663 + salt * 83492791 + 0x5bd1e995) & 0xFFFFFFFF
	x = ((x >> 16) ^ x) * 0x45d9f3b & 0xFFFFFFFF
	x = ((x >> 16) ^ x) * 0x45d9f3b & 0xFFFFFFFF
	return (x >> 16) ^ x


## The offsets and the world y of rows 0..n of one seed, grown on demand. `offset_for` and
## `row_y` chain row after row, so a camera pass would redo the whole chain for every call.
static var _chains: Dictionary = {}


static func _chain(seed_value: int, row: int) -> Dictionary:
	var chain: Dictionary = _chains.get(seed_value, {})
	if chain.is_empty():
		chain = {"offsets": PackedInt32Array([0]), "ys": PackedInt32Array([0]), "run_sign": 0, "run_len": 0}
		_chains[seed_value] = chain
	var offsets: PackedInt32Array = chain.offsets
	var ys: PackedInt32Array = chain.ys
	var run_sign: int = chain.run_sign
	var run_len: int = chain.run_len
	for r in range(offsets.size(), row + 1):
		var raw := int(mix(seed_value, r, 1) % (OFFSET_MAX * 2 + 1)) - OFFSET_MAX
		var sign_now := 1 if raw >= 0 else -1
		if sign_now == run_sign and run_len >= SAME_SIGN_MAX:
			raw = -raw if raw != 0 else -1
			sign_now = -sign_now
		if sign_now == run_sign:
			run_len += 1
		else:
			run_sign = sign_now
			run_len = 1
		offsets.append(raw)
		ys.append(ys[r - 1] + pitch_for(seed_value, r))
	chain.offsets = offsets
	chain.ys = ys
	chain.run_sign = run_sign
	chain.run_len = run_len
	return chain


## Sideways offset of the ledge on `row` from the column centre, -OFFSET_MAX to +OFFSET_MAX.
## Row 0 (the berth) is centred. No sign repeats more than SAME_SIGN_MAX times in a row.
static func offset_for(seed_value: int, row: int) -> int:
	if row <= 0:
		return 0
	return _chain(seed_value, row).offsets[row]


## Distance in world pixels from the ledge on `row - 1` down to the ledge on `row`.
static func pitch_for(seed_value: int, row: int) -> int:
	if row <= 0:
		return 0
	return PITCH_MIN + int(mix(seed_value, row, 2) % (PITCH_MAX - PITCH_MIN + 1))


## World y (top of the ledge sprite) of `row`, counted from the berth ledge at 0.
static func row_y(seed_value: int, row: int) -> int:
	if row <= 0:
		return 0
	return _chain(seed_value, row).ys[row]


## World x (centre of the ledge sprite) of a cell, relative to the column centre.
static func cell_x(seed_value: int, row: int, column: int) -> int:
	var base := offset_for(seed_value, row)
	if column == LEFT:
		return base - FORK_GAP / 2
	if column == RIGHT:
		return base + FORK_GAP / 2
	return base
