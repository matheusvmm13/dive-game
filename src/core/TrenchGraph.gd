class_name TrenchGraph
extends RefCounted

## The trench as a straight column of tiles. Depth is the 1-based row; depth 0 is
## the submarine and has no tile.

## A tile with its depth.
class TileAt:
	var depth: int
	var tile: TrenchTile

	func _init(tile_depth: int, tile_ref: TrenchTile) -> void:
		depth = tile_depth
		tile = tile_ref


var tiles: Array[TrenchTile] = []


func add(tile: TrenchTile) -> void:
	tiles.append(tile)


func length() -> int:
	return tiles.size()


func tile_at(depth: int) -> TrenchTile:
	if depth < 1 or depth > tiles.size():
		return null
	return tiles[depth - 1]


## Depth of a tile, or -1 if it is not in this trench.
func depth_of(tile: TrenchTile) -> int:
	var index := tiles.find(tile)
	return index + 1 if index != -1 else -1


## Tiles deeper than `depth`, nearest first.
func tiles_below(depth: int) -> Array[TileAt]:
	var below: Array[TileAt] = []
	for d in range(maxi(depth, 0) + 1, tiles.size() + 1):
		below.append(TileAt.new(d, tiles[d - 1]))
	return below


## Between dives Empty Sand vanishes and deeper tiles slide up. Returns where each
## tile went so a view can animate it.
func collapse() -> CollapsePlan:
	var plan := CollapsePlan.new()
	var kept: Array[TrenchTile] = []
	for index in tiles.size():
		var tile := tiles[index]
		if tile.vanishes_on_collapse():
			plan.entries.append(CollapsePlan.Entry.new(tile, index + 1, 0))
		else:
			kept.append(tile)
			plan.entries.append(CollapsePlan.Entry.new(tile, index + 1, kept.size()))
	tiles = kept
	return plan


## Blackout loot lands in a single Abyssal Ruin Stack on the very bottom tile. An
## existing stack (or a mystery treasure lying there) is merged into it. A hazard
## tile at the bottom is kept and the stack goes one tile below it.
func deposit_ruin_stack(loot: Array[Treasure]) -> void:
	if loot.is_empty():
		return
	var pile: Array[Treasure] = loot.duplicate()
	if tiles.is_empty():
		tiles.append(TrenchTile.ruin_stack(pile))
		return
	var bottom := tiles[tiles.size() - 1]
	if bottom.has_coral or bottom.has_vent or bottom.has_current():
		tiles.append(TrenchTile.ruin_stack(pile))
		return
	pile.append_array(bottom.treasures)
	tiles[tiles.size() - 1] = TrenchTile.ruin_stack(pile)


func clone() -> TrenchGraph:
	var copy := TrenchGraph.new()
	for tile in tiles:
		copy.tiles.append(tile.clone())
	return copy
