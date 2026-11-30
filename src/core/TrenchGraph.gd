class_name TrenchGraph
extends RefCounted

## Trench layout as an ordered list of segments, each a TrenchTile (single
## file) or a ForkBlock. Depth is the 1-based index along the route a player
## takes; depth 0 is the submarine and has no tile. Lane choices are indexed by
## fork order and default to the left lane.

## `TileAt.lane` for tiles that are not in a fork (otherwise ForkBlock.LEFT / RIGHT).
const SINGLE_FILE := -1


## A tile with the depth it has along its own route.
class TileAt:
	var depth: int
	var order: int
	var tile: TrenchTile
	var lane: int

	func _init(tile_depth: int, tile_order: int, tile_ref: TrenchTile, tile_lane: int) -> void:
		depth = tile_depth
		order = tile_order
		tile = tile_ref
		lane = tile_lane


var segments: Array = []


func add_row(tile: TrenchTile) -> void:
	segments.append(tile)


func add_fork(left: Array[TrenchTile], right: Array[TrenchTile]) -> void:
	segments.append(ForkBlock.new(left, right))


## Blackout loot goes into stack tiles appended below the last row (TrenchEnd).
## Any stack already there is merged in and re-sorted so the best loot sits on
## top, with at most RUIN_STACK_CAPACITY treasures per tile.
func deposit_ruin_stack(loot: Array[Treasure]) -> void:
	var pile: Array[Treasure] = loot.duplicate()
	while not segments.is_empty() and segments.back() is TrenchTile and segments.back().is_ruin_stack:
		pile.append_array(segments.pop_back().treasures)
	pile.sort_custom(func(a: Treasure, b: Treasure): return a.points > b.points)
	for start in range(0, pile.size(), TrenchTile.RUIN_STACK_CAPACITY):
		segments.append(TrenchTile.ruin_stack(pile.slice(start, start + TrenchTile.RUIN_STACK_CAPACITY)))


func clone() -> TrenchGraph:
	var copy := TrenchGraph.new()
	for segment in segments:
		copy.segments.append(segment.clone())
	return copy


## Every tile in a fixed order (single rows; a fork's left lane then its right
## lane), so a tile can be named by index and the index survives clone().
func flat_tiles() -> Array[TrenchTile]:
	var flat: Array[TrenchTile] = []
	for segment in segments:
		if segment is ForkBlock:
			flat.append_array(segment.left)
			flat.append_array(segment.right)
		else:
			flat.append(segment)
	return flat


func tile_index(tile: TrenchTile) -> int:
	return flat_tiles().find(tile)


func fork_count() -> int:
	var count := 0
	for segment in segments:
		if segment is ForkBlock:
			count += 1
	return count


func route(lane_choices: Array[int]) -> Array[TrenchTile]:
	var tiles: Array[TrenchTile] = []
	var fork_index := 0
	for segment in segments:
		if segment is ForkBlock:
			tiles.append_array(segment.lane(_lane_for(lane_choices, fork_index)))
			fork_index += 1
		else:
			tiles.append(segment)
	return tiles


## Every tile in the trench, both lanes of each fork included, shallowest first
## (left lane before right at equal depth). Depths follow the chosen route.
func all_tiles(lane_choices: Array[int]) -> Array[TileAt]:
	var found: Array[TileAt] = []
	var depth := 0
	var fork_index := 0
	for segment in segments:
		if segment is ForkBlock:
			for lane in [ForkBlock.LEFT, ForkBlock.RIGHT]:
				var lane_tiles: Array[TrenchTile] = segment.lane(lane)
				for i in lane_tiles.size():
					found.append(TileAt.new(depth + 1 + i, found.size(), lane_tiles[i], lane))
			depth += segment.lane(_lane_for(lane_choices, fork_index)).size()
			fork_index += 1
		else:
			depth += 1
			found.append(TileAt.new(depth, found.size(), segment, SINGLE_FILE))
	found.sort_custom(func(a: TileAt, b: TileAt): return a.depth < b.depth or (a.depth == b.depth and a.order < b.order))
	return found


## Tiles one row above or below `depth` on the route, plus the parallel tile in
## the other lane when `depth` is inside a fork. Depth 0 (the submarine) touches row 1.
func adjacent_tiles(depth: int, lane_choices: Array[int]) -> Array[TrenchTile]:
	var tiles := route(lane_choices)
	var found: Array[TrenchTile] = []
	if depth - 1 >= 1 and depth - 1 <= tiles.size():
		found.append(tiles[depth - 2])
	if depth + 1 >= 1 and depth + 1 <= tiles.size():
		found.append(tiles[depth])
	var here := tile_at(depth, lane_choices)
	if here != null:
		for segment in segments:
			if segment is ForkBlock:
				var index: int = segment.left.find(here)
				if index != -1 and index < segment.right.size():
					found.append(segment.right[index])
				index = segment.right.find(here)
				if index != -1 and index < segment.left.size():
					found.append(segment.left[index])
	return found


## Depth of a tile along its own lane, or -1 if it is not in this trench.
func depth_of(tile: TrenchTile, lane_choices: Array[int]) -> int:
	for entry in all_tiles(lane_choices):
		if entry.tile == tile:
			return entry.depth
	return -1


func length(lane_choices: Array[int]) -> int:
	return route(lane_choices).size()


func tile_at(depth: int, lane_choices: Array[int]) -> TrenchTile:
	var tiles := route(lane_choices)
	if depth < 1 or depth > tiles.size():
		return null
	return tiles[depth - 1]


## Depth of the first row inside the fork, or -1 if there is no such fork.
func fork_entry_depth(fork_index: int, lane_choices: Array[int]) -> int:
	var depth := 0
	var index := 0
	for segment in segments:
		if segment is ForkBlock:
			if index == fork_index:
				return depth + 1
			depth += segment.lane(_lane_for(lane_choices, index)).size()
			index += 1
		else:
			depth += 1
	return -1


func reactivate_vents() -> void:
	for segment in segments:
		if segment is ForkBlock:
			for tile in segment.left + segment.right:
				tile.vent_dormant = false
		else:
			segment.vent_dormant = false


## Between dives: Empty Sand vanishes lane by lane. A fork with one lane left
## unwraps into single file; with none left it disappears.
func collapse() -> void:
	var next: Array = []
	for segment in segments:
		if segment is ForkBlock:
			var left := _survivors(segment.left)
			var right := _survivors(segment.right)
			if left.is_empty() and right.is_empty():
				continue
			if left.is_empty():
				next.append_array(right)
			elif right.is_empty():
				next.append_array(left)
			else:
				next.append(ForkBlock.new(left, right))
		elif not segment.vanishes_on_collapse():
			next.append(segment)
	segments = next


func _lane_for(lane_choices: Array[int], fork_index: int) -> int:
	return lane_choices[fork_index] if fork_index < lane_choices.size() else ForkBlock.LEFT


func _survivors(lane: Array[TrenchTile]) -> Array[TrenchTile]:
	var kept: Array[TrenchTile] = []
	for tile in lane:
		if not tile.vanishes_on_collapse():
			kept.append(tile)
	return kept
