class_name TrenchTile
extends RefCounted

## One tile of the trench (locked rules §3): Mystery Treasure, Empty Sand, Ocean
## Current, Brittle Coral, Thermal Vent, or the Abyssal Ruin Stack.

var treasures: Array[Treasure] = []
var is_ruin_stack: bool = false
var empty_sand: bool = false
var has_coral: bool = false
var has_vent: bool = false
## 0 = no current, otherwise Direction.DOWN or Direction.UP.
var current_dir: int = 0
## Tiles a current pushes at turn end. Locked rules and generated trenches use 1;
## only the scripted teaching levels place a 2.
var current_strength: int = 1
## A gadget flipped this current; it flips back when the next dive starts.
var current_flipped: bool = false
## Sonar showed this tile's exact points. A stack is always face-up.
var revealed: bool = false


static func mystery(treasure: Treasure) -> TrenchTile:
	var tile := TrenchTile.new()
	tile.treasures.append(treasure)
	return tile


static func sand() -> TrenchTile:
	var tile := TrenchTile.new()
	tile.empty_sand = true
	return tile


static func coral() -> TrenchTile:
	var tile := TrenchTile.new()
	tile.has_coral = true
	return tile


static func vent() -> TrenchTile:
	var tile := TrenchTile.new()
	tile.has_vent = true
	return tile


static func current(direction: int, strength: int = 1) -> TrenchTile:
	var tile := TrenchTile.new()
	tile.current_dir = direction
	tile.current_strength = strength
	return tile


static func ruin_stack(loot: Array[Treasure]) -> TrenchTile:
	var tile := TrenchTile.new()
	tile.is_ruin_stack = true
	tile.revealed = true
	for treasure in loot:
		treasure.stacked = true
		tile.treasures.append(treasure)
	return tile


func is_mystery() -> bool:
	return not treasures.is_empty() and not is_ruin_stack


func is_unrevealed_mystery() -> bool:
	return is_mystery() and not revealed


func is_empty_sand() -> bool:
	return empty_sand and treasures.is_empty() and not is_ruin_stack and not has_coral


func has_current() -> bool:
	return current_dir != 0


func highest_dots() -> int:
	var highest := 0
	for treasure in treasures:
		highest = maxi(highest, treasure.dots)
	return highest


## Only Empty Sand vanishes between dives; every other tile stays.
func vanishes_on_collapse() -> bool:
	return is_empty_sand()


func take(treasure: Treasure) -> void:
	treasures.erase(treasure)
	if treasures.is_empty():
		is_ruin_stack = false
		empty_sand = true


## Lifts the whole Ruin Stack (it fills one backpack slot).
func take_stack() -> Array[Treasure]:
	var taken := treasures.duplicate()
	treasures.clear()
	is_ruin_stack = false
	empty_sand = true
	return taken


## A dropped treasure lies face-up on the (empty) tile.
func put(treasure: Treasure) -> void:
	treasures.append(treasure)
	empty_sand = false
	revealed = true


func smash() -> void:
	has_coral = false
	empty_sand = true


func flip_current() -> void:
	current_dir = -current_dir
	current_flipped = not current_flipped


func restore_current() -> void:
	if current_flipped:
		flip_current()


func clone() -> TrenchTile:
	var copy := TrenchTile.new()
	copy.is_ruin_stack = is_ruin_stack
	copy.empty_sand = empty_sand
	copy.has_coral = has_coral
	copy.has_vent = has_vent
	copy.current_dir = current_dir
	copy.current_strength = current_strength
	copy.current_flipped = current_flipped
	copy.revealed = revealed
	for treasure in treasures:
		copy.treasures.append(treasure.clone())
	return copy
