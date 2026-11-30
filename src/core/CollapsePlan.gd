class_name CollapsePlan
extends RefCounted

## Where every tile went when the trench collapsed between dives: Empty Sand
## vanishes (`to_depth` 0) and the rest slides up to a new depth.


class Entry:
	var tile: TrenchTile
	var from_depth: int
	## Depth after the collapse, or 0 when the tile vanished.
	var to_depth: int

	func _init(moved: TrenchTile, from: int, to: int) -> void:
		tile = moved
		from_depth = from
		to_depth = to

	func vanishes() -> bool:
		return to_depth == 0


var entries: Array[Entry] = []


func survivors() -> Array[Entry]:
	return entries.filter(func(entry: Entry) -> bool: return not entry.vanishes())


func vanished() -> Array[Entry]:
	return entries.filter(func(entry: Entry) -> bool: return entry.vanishes())
