class_name TrenchTile
extends RefCounted

const RUIN_STACK_CAPACITY := 3

## One row of the trench. A tile holds at most one terrain feature.

## 0 = no current, otherwise Direction.DOWN or Direction.UP.
var current_dir: int = 0
## Tiles pushed per turn (1 or 2).
var current_strength: int = 0

## Hydro-Anchor flipped this current; it flips back when the next dive starts.
var current_flipped: bool = false

## Risky-lane Gadget Cache. Picking it up is a gadget-wave concern.
var has_gadget_cache: bool = false

var has_vent: bool = false
## A vent triggers once per dive; TrenchGraph.reactivate_vents() resets it.
var vent_dormant: bool = false

## Treasure lying on the tile. A mystery tile holds one; dropped loot can add more.
var treasures: Array[Treasure] = []
## Abyssal Ruin Stack: dropped treasure, face-up, highest value first.
var is_ruin_stack: bool = false

## Sonar flips Mystery Tiles face-up for good, even across dives.
var revealed: bool = false

## Treasure already taken. Plain empty tiles vanish in the next collapse.
var empty_sand: bool = false


static func plain() -> TrenchTile:
	return TrenchTile.new()


static func empty() -> TrenchTile:
	var tile := TrenchTile.new()
	tile.empty_sand = true
	return tile


static func with_treasure(treasure: Treasure) -> TrenchTile:
	var tile := TrenchTile.new()
	tile.treasures.append(treasure)
	return tile


static func ruin_stack(loot: Array[Treasure]) -> TrenchTile:
	var tile := TrenchTile.new()
	tile.is_ruin_stack = true
	tile.revealed = true
	for treasure in loot:
		tile.put(treasure)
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


## Overlays for generation: a tile holds at most one terrain feature.
func add_current(direction: int, strength: int) -> void:
	current_dir = direction
	current_strength = strength


func flip_current() -> void:
	current_dir = -current_dir
	current_flipped = not current_flipped


func restore_current() -> void:
	if current_flipped:
		flip_current()


func add_vent() -> void:
	has_vent = true


func is_unrevealed_mystery() -> bool:
	return not treasures.is_empty() and not revealed and not is_ruin_stack


func top_treasure() -> Treasure:
	return treasures[0] if not treasures.is_empty() else null


func can_accept_drop(count: int) -> bool:
	if is_ruin_stack:
		return treasures.size() + count <= RUIN_STACK_CAPACITY
	return treasures.is_empty()


## An emptied Ruin Stack turns back into Empty Sand.
func take(treasure: Treasure) -> void:
	treasures.erase(treasure)
	if treasures.is_empty():
		is_ruin_stack = false
		empty_sand = true


## Dropped loot lies face-up.
func put(treasure: Treasure) -> void:
	treasures.append(treasure)
	empty_sand = false
	revealed = true
	if is_ruin_stack:
		treasures.sort_custom(func(a: Treasure, b: Treasure): return a.points > b.points)


## Vents never collapse; current and cache tiles are terrain, not Empty Sand.
func vanishes_on_collapse() -> bool:
	return empty_sand and treasures.is_empty() and not has_vent and not has_current() \
		and not has_gadget_cache


func clone() -> TrenchTile:
	var copy := TrenchTile.new()
	copy.current_dir = current_dir
	copy.current_strength = current_strength
	copy.current_flipped = current_flipped
	copy.has_gadget_cache = has_gadget_cache
	copy.has_vent = has_vent
	copy.vent_dormant = vent_dormant
	copy.is_ruin_stack = is_ruin_stack
	copy.revealed = revealed
	copy.empty_sand = empty_sand
	for treasure in treasures:
		copy.treasures.append(treasure.clone())
	return copy
