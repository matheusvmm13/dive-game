class_name TrenchGraph
extends RefCounted

## Trench layout as an ordered list of segments. Depth is the 1-based index
## along the route; depth 0 is the submarine and has no tile.

var segments: Array[TrenchTile] = []


func add_row(tile: TrenchTile) -> void:
	segments.append(tile)


func reactivate_vents() -> void:
	for tile in segments:
		tile.vent_dormant = false


func route(_lane_choices: Array[int]) -> Array[TrenchTile]:
	return segments.duplicate()


func length(lane_choices: Array[int]) -> int:
	return route(lane_choices).size()


func tile_at(depth: int, lane_choices: Array[int]) -> TrenchTile:
	var tiles := route(lane_choices)
	if depth < 1 or depth > tiles.size():
		return null
	return tiles[depth - 1]
