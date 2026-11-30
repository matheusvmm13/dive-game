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

## Treasure already taken. Plain empty tiles vanish in the next collapse.
var empty_sand: bool = false


static func plain() -> TrenchTile:
	return TrenchTile.new()


static func empty() -> TrenchTile:
	var tile := TrenchTile.new()
	tile.empty_sand = true
	return tile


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


## Vents never collapse; a current tile is terrain, not Empty Sand.
func vanishes_on_collapse() -> bool:
	return empty_sand and not has_vent and not has_current()
