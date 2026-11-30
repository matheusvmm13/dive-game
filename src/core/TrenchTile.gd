class_name TrenchTile
extends RefCounted

## One row of the trench. A tile holds at most one terrain feature.

## 0 = no current, otherwise Direction.DOWN or Direction.UP.
var current_dir: int = 0
## Tiles pushed per turn (1 or 2).
var current_strength: int = 0

var has_vent: bool = false
## A vent triggers once per dive; TrenchGraph.reactivate_vents() resets it.
var vent_dormant: bool = false


static func plain() -> TrenchTile:
	return TrenchTile.new()


static func vent() -> TrenchTile:
	var tile := TrenchTile.new()
	tile.has_vent = true
	return tile


static func with_current(direction: int, strength: int) -> TrenchTile:
	var tile := TrenchTile.new()
	tile.current_dir = direction
	tile.current_strength = strength
	return tile


func has_current() -> bool:
	return current_dir != 0
