class_name TrenchTile
extends RefCounted

## One tile of the trench (locked rules §3 and DECISIONS 0005, 0007): Mystery
## Treasure, Empty Sand, Ocean Current, Brittle Coral, Thermal Vent, Lost Loot,
## Cable Snag or Toxic Pocket.

var treasures: Array[Treasure] = []
var is_lost_loot: bool = false
var empty_sand: bool = false
var has_coral: bool = false
var has_vent: bool = false
## 0 = no current, otherwise Direction.DOWN or Direction.UP. Push is always 1 tile.
var current_dir: int = 0
## A tool flipped this current; it flips back when the next dive starts.
var current_flipped: bool = false
## Cable Snag: entering costs 1 extra movement every time. Never clears alone.
var has_cable_snag: bool = false
## Toxic Pocket: entering costs 2 O2 once per entry.
var has_toxic_pocket: bool = false
## Sealed Case: Salvage X>=2 opens for +1 Power Cell.
var has_sealed_case: bool = false
## Silt Cloud: Sonar cannot read a relic inside it.
var has_silt_cloud: bool = false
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


static func current(direction: int) -> TrenchTile:
	var tile := TrenchTile.new()
	tile.current_dir = direction
	return tile


static func cable_snag() -> TrenchTile:
	var tile := TrenchTile.new()
	tile.has_cable_snag = true
	return tile


static func toxic_pocket() -> TrenchTile:
	var tile := TrenchTile.new()
	tile.has_toxic_pocket = true
	return tile


static func sealed_case() -> TrenchTile:
	var tile := TrenchTile.new()
	tile.has_sealed_case = true
	return tile


static func silt_cloud(treasure: Treasure) -> TrenchTile:
	var tile := mystery(treasure)
	tile.has_silt_cloud = true
	return tile


static func lost_loot(loot: Array[Treasure]) -> TrenchTile:
	var tile := TrenchTile.new()
	tile.is_lost_loot = true
	tile.revealed = true
	for treasure in loot:
		treasure.stacked = true
		tile.treasures.append(treasure)
	return tile


func is_mystery() -> bool:
	return not treasures.is_empty() and not is_lost_loot


func is_unrevealed_mystery() -> bool:
	return is_mystery() and not revealed


func is_empty_sand() -> bool:
	return empty_sand and treasures.is_empty() and not is_lost_loot and not has_coral \
		and not has_cable_snag and not has_toxic_pocket and not has_sealed_case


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
		is_lost_loot = false
		empty_sand = true


## Lifts the whole Ruin Stack (it fills one backpack slot).
func take_stack() -> Array[Treasure]:
	var taken := treasures.duplicate()
	treasures.clear()
	is_lost_loot = false
	empty_sand = true
	return taken


## A dropped treasure lies face-up on the (empty) tile with its points shown.
func put(treasure: Treasure) -> void:
	treasure.known = true
	treasure.known_identity = true
	treasures.append(treasure)
	empty_sand = false
	revealed = true


func smash() -> void:
	has_coral = false
	empty_sand = true


## Charge Pick: clears a Cable Snag into Empty Sand.
func clear_snag() -> void:
	has_cable_snag = false
	empty_sand = true


func open_case() -> void:
	has_sealed_case = false
	empty_sand = true


func flip_current() -> void:
	current_dir = -current_dir
	current_flipped = not current_flipped


func restore_current() -> void:
	if current_flipped:
		flip_current()


func clone() -> TrenchTile:
	var copy := TrenchTile.new()
	copy.is_lost_loot = is_lost_loot
	copy.empty_sand = empty_sand
	copy.has_coral = has_coral
	copy.has_vent = has_vent
	copy.current_dir = current_dir
	copy.current_flipped = current_flipped
	copy.has_cable_snag = has_cable_snag
	copy.has_toxic_pocket = has_toxic_pocket
	copy.has_sealed_case = has_sealed_case
	copy.has_silt_cloud = has_silt_cloud
	copy.revealed = revealed
	for treasure in treasures:
		copy.treasures.append(treasure.clone())
	return copy
