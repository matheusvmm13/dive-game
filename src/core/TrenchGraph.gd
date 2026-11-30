class_name TrenchGraph
extends RefCounted

## The trench: a column of tiles, with optional mini-forks that split it into two
## parallel lanes for a few rows (a fast safe lane and a longer relic lane in the
## teaching levels). The diver walks a single *route*: the plain tiles plus the
## chosen lane of each fork. Depth is the 1-based position along the route; depth 0
## is the submarine and has no tile. Everything that walks, scans or picks up
## works on the route; only drawing and lane choice look at the other lane.

## Two parallel lanes (0 = left, 1 = right) with the lane in use.
class ForkBlock:
	var lanes: Array = [[] as Array[TrenchTile], [] as Array[TrenchTile]]
	var chosen: int = 0

	func lane_tiles(lane: int) -> Array[TrenchTile]:
		var typed: Array[TrenchTile] = []
		typed.assign(lanes[lane])
		return typed

	func clone() -> ForkBlock:
		var copy := ForkBlock.new()
		copy.chosen = chosen
		for lane in 2:
			var tiles: Array[TrenchTile] = []
			for tile in lanes[lane]:
				tiles.append(tile.clone())
			copy.lanes[lane] = tiles
		return copy


## A fork as the route sees it.
class ForkInfo:
	var block: ForkBlock
	## Order of the fork along the route.
	var index: int
	## Depth of the first tile of either lane.
	var start: int
	## Display row of the first tile of either lane.
	var start_row: int
	var chosen: int

	func lane_length(lane: int) -> int:
		return block.lanes[lane].size()

	func lane_tiles(lane: int) -> Array[TrenchTile]:
		return block.lane_tiles(lane)

	## Rows the fork spans on screen (the longer lane).
	func rows() -> int:
		return maxi(lane_length(0), lane_length(1))


## A tile with its depth.
class TileAt:
	var depth: int
	var tile: TrenchTile

	func _init(tile_depth: int, tile_ref: TrenchTile) -> void:
		depth = tile_depth
		tile = tile_ref


## Where a tile is drawn: its depth, its row and, for fork lanes, which lane.
class Placement:
	var tile: TrenchTile
	var depth: int
	## Display row. Equal to the depth, except below a fork whose lane in use is the
	## shorter one: the rest of the trench is drawn below the longer lane.
	var row: int
	var fork_index: int = -1
	var lane: int = -1
	var on_route: bool = true


## The route (read-only by convention): plain tiles plus each fork's chosen lane.
var tiles: Array[TrenchTile] = []

var _segments: Array = []
var _forks: Array[ForkInfo] = []


func add(tile: TrenchTile) -> void:
	_segments.append(tile)
	_rebuild()


## Adds a fork after everything so far. Both lanes need at least one tile.
func add_fork(left: Array[TrenchTile], right: Array[TrenchTile]) -> ForkBlock:
	assert(not left.is_empty() and not right.is_empty())
	var block := ForkBlock.new()
	block.lanes = [left, right]
	_segments.append(block)
	_rebuild()
	return block


func length() -> int:
	return tiles.size()


func tile_at(depth: int) -> TrenchTile:
	if depth < 1 or depth > tiles.size():
		return null
	return tiles[depth - 1]


## Depth of a tile on the route, or -1 if it is not on it (including the lane not taken).
func depth_of(tile: TrenchTile) -> int:
	var index := tiles.find(tile)
	return index + 1 if index != -1 else -1


## Route tiles deeper than `depth`, nearest first.
func tiles_below(depth: int) -> Array[TileAt]:
	var below: Array[TileAt] = []
	for d in range(maxi(depth, 0) + 1, tiles.size() + 1):
		below.append(TileAt.new(d, tiles[d - 1]))
	return below


func forks() -> Array[ForkInfo]:
	return _forks


## Takes `lane` of fork `fork_index`; the rest of the route slides to fit.
func choose_lane(fork_index: int, lane: int) -> bool:
	if fork_index < 0 or fork_index >= _forks.size() or lane < 0 or lane > 1:
		return false
	_forks[fork_index].block.chosen = lane
	_rebuild()
	return true


## Every tile, including the lane not taken.
func all_tiles() -> Array[TrenchTile]:
	var found: Array[TrenchTile] = []
	for segment in _segments:
		if segment is ForkBlock:
			for lane in 2:
				found.append_array(segment.lanes[lane])
		else:
			found.append(segment)
	return found


## Every tile with its depth and lane, for drawing and destination search.
func placements() -> Array[Placement]:
	var found: Array[Placement] = []
	var depth := 0
	var extra_rows := 0
	var fork_index := 0
	for segment in _segments:
		if segment is ForkBlock:
			for lane in 2:
				for i in segment.lanes[lane].size():
					var placed := Placement.new()
					placed.tile = segment.lanes[lane][i]
					placed.depth = depth + 1 + i
					placed.row = placed.depth + extra_rows
					placed.fork_index = fork_index
					placed.lane = lane
					placed.on_route = lane == segment.chosen
					found.append(placed)
			var used: int = segment.lanes[segment.chosen].size()
			var longest: int = maxi(segment.lanes[0].size(), segment.lanes[1].size())
			depth += used
			extra_rows += longest - used
			fork_index += 1
		else:
			depth += 1
			var placed := Placement.new()
			placed.tile = segment
			placed.depth = depth
			placed.row = depth + extra_rows
			found.append(placed)
	return found


## The display row of a depth on the route (0 for the submarine).
func row_of(depth: int) -> int:
	if depth <= 0:
		return 0
	for placed in placements():
		if placed.on_route and placed.depth == depth:
			return placed.row
	return depth


## Between dives Empty Sand vanishes and deeper tiles slide up, lane by lane. A fork
## with a lane left empty unwraps into the other lane's tiles. Returns where each
## route tile went so a view can animate it.
func collapse() -> CollapsePlan:
	var before := tiles.duplicate()
	var kept: Array = []
	for segment in _segments:
		if segment is ForkBlock:
			for lane in 2:
				segment.lanes[lane] = _without_sand(segment.lanes[lane])
			var left_empty: bool = segment.lanes[0].is_empty()
			var right_empty: bool = segment.lanes[1].is_empty()
			if left_empty or right_empty:
				kept.append_array(segment.lanes[1] if left_empty else segment.lanes[0])
			else:
				kept.append(segment)
		elif not segment.vanishes_on_collapse():
			kept.append(segment)
	_segments = kept
	_rebuild()
	var plan := CollapsePlan.new()
	for index in before.size():
		plan.entries.append(CollapsePlan.Entry.new(before[index], index + 1, maxi(tiles.find(before[index]) + 1, 0)))
	return plan


## Blackout loot lands in a single Abyssal Ruin Stack on the very bottom tile. An
## existing stack (or a mystery treasure lying there) is merged into it. A hazard
## tile at the bottom, or a fork, is kept and the stack goes one tile below it.
func deposit_ruin_stack(loot: Array[Treasure]) -> void:
	if loot.is_empty():
		return
	var pile: Array[Treasure] = loot.duplicate()
	var last: Variant = _segments.back() if not _segments.is_empty() else null
	if last == null or last is ForkBlock or last.has_coral or last.has_vent or last.has_current():
		_segments.append(TrenchTile.ruin_stack(pile))
	else:
		pile.append_array(last.treasures)
		_segments[_segments.size() - 1] = TrenchTile.ruin_stack(pile)
	_rebuild()


func clone() -> TrenchGraph:
	var copy := TrenchGraph.new()
	for segment in _segments:
		copy._segments.append(segment.clone())
	copy._rebuild()
	return copy


func _without_sand(lane: Array) -> Array[TrenchTile]:
	var kept: Array[TrenchTile] = []
	for tile in lane:
		if not tile.vanishes_on_collapse():
			kept.append(tile)
	return kept


func _rebuild() -> void:
	tiles = []
	_forks = []
	var extra_rows := 0
	for segment in _segments:
		if segment is ForkBlock:
			var info := ForkInfo.new()
			info.block = segment
			info.index = _forks.size()
			info.start = tiles.size() + 1
			info.start_row = info.start + extra_rows
			info.chosen = segment.chosen
			_forks.append(info)
			tiles.append_array(segment.lanes[segment.chosen])
			extra_rows += info.rows() - segment.lanes[segment.chosen].size()
		else:
			tiles.append(segment)
