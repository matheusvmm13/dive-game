class_name Tools
extends RefCounted

## The 12 one-time Tool Cards (GDD section 5.5). Playing one does not shift the
## conveyor. Six Common, six Rare. The ids match assets/data/tools.

const CONVEYOR_CLUTCH: StringName = &"conveyor_clutch"
const REVERSE_GEAR: StringName = &"reverse_gear"
const BALLAST_BALLOON: StringName = &"ballast_balloon"
const HYDRO_ANCHOR: StringName = &"hydro_anchor"
const THERMAL_SIPHON: StringName = &"thermal_siphon"
const SPARE_TANK: StringName = &"spare_tank"
const MAGNETIC_GRAPPLE: StringName = &"magnetic_grapple"
const EMERGENCY_OVERCLOCK: StringName = &"emergency_overclock"
const PING: StringName = &"ping"
const LOADED_DICE: StringName = &"loaded_dice"
const LIFT_BAG: StringName = &"lift_bag"
const CHARGE_PICK: StringName = &"charge_pick"

const COMMON: Array[StringName] = [
	SPARE_TANK, THERMAL_SIPHON, REVERSE_GEAR, EMERGENCY_OVERCLOCK, PING, CHARGE_PICK,
]
const RARE: Array[StringName] = [
	CONVEYOR_CLUTCH, LOADED_DICE, BALLAST_BALLOON, MAGNETIC_GRAPPLE, LIFT_BAG, HYDRO_ANCHOR,
]
const ALL: Array[StringName] = [
	SPARE_TANK, THERMAL_SIPHON, REVERSE_GEAR, EMERGENCY_OVERCLOCK, PING, CHARGE_PICK,
	CONVEYOR_CLUTCH, LOADED_DICE, BALLAST_BALLOON, MAGNETIC_GRAPPLE, LIFT_BAG, HYDRO_ANCHOR,
]


static func as_strings(ids: Array[StringName] = ALL) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		out.append(String(id))
	return out

const CLUTCH_SLOTS := 2
const HYDRO_RANGE := 4
const GRAPPLE_RANGE := 2
const SIPHON_O2 := 4
const CANISTER_O2 := 5
const CANISTER_POWER_CELL_O2 := 6
const OVERCLOCK_COST := 2
const OVERCLOCK_POWER_CELLS := 2
const PICK_RANGE := 1
const DICE_RANGE := 3


## Validates the target first and only then mutates, so a refused use changes nothing.
static func use(dive: TurnResolver, tool_id: StringName, target: ToolTarget) -> bool:
	match tool_id:
		CONVEYOR_CLUTCH:
			return dive.conveyor.slide_right(target.slot, CLUTCH_SLOTS)
		REVERSE_GEAR:
			dive.conveyor.swap_ends()
			return true
		BALLAST_BALLOON:
			if target.treasure == null or not dive.carried.has(target.treasure):
				return false
			target.treasure.weightless = true
			target.treasure.o2_free = true
			return true
		HYDRO_ANCHOR:
			if not _within(dive, target.tile, HYDRO_RANGE) or not target.tile.has_current():
				return false
			target.tile.flip_current()
			return true
		THERMAL_SIPHON:
			if not _vent_nearby(dive):
				return false
			dive.o2 = mini(dive.max_o2(), dive.o2 + SIPHON_O2)
			return true
		SPARE_TANK:
			if dive.o2 <= CANISTER_POWER_CELL_O2:
				dive.conveyor.gain_power_cell()
			dive.o2 = mini(dive.max_o2(), dive.o2 + CANISTER_O2)
			return true
		MAGNETIC_GRAPPLE:
			if not _within(dive, target.tile, GRAPPLE_RANGE):
				return false
			if not target.tile.is_mystery() or not dive.backpack_has_room():
				return false
			dive.pick_up(target.tile, target.tile.treasures[0])
			return true
		EMERGENCY_OVERCLOCK:
			if dive.o2 <= OVERCLOCK_COST:
				return false
			dive.o2 -= OVERCLOCK_COST
			dive.conveyor.gain_power_cell(OVERCLOCK_POWER_CELLS)
			return true
		LIFT_BAG:
			dive.backpack_bonus += 1
			return true
		CHARGE_PICK:
			if not _within(dive, target.tile, PICK_RANGE):
				return false
			if target.tile.has_coral:
				target.tile.smash()
				return true
			if target.tile.has_cable_snag:
				target.tile.clear_snag()
				return true
			return false
		PING:
			return _ping(dive)
		LOADED_DICE:
			return _loaded_dice(dive, target)
	return false


## Nearest hidden relic ahead: tier and identity only. Silt Cloud does not block.
static func _ping(dive: TurnResolver) -> bool:
	for entry in dive.trench.tiles_below(dive.depth):
		if not entry.tile.is_unrevealed_mystery():
			continue
		entry.tile.revealed = true
		for treasure in entry.tile.treasures:
			treasure.known_identity = true
			treasure.known = false
		return true
	return false


## Re-roll a hidden relic within 3 tiles, then reveal tier and identity only.
static func _loaded_dice(dive: TurnResolver, target: ToolTarget) -> bool:
	if target.tile == null or not target.tile.is_unrevealed_mystery():
		return false
	if not _within(dive, target.tile, DICE_RANGE):
		return false
	var depth := dive.trench.depth_of(target.tile)
	var zone := ChunkAssembler.zone_of_depth(depth)
	var rolled := RelicSource.roll_treasure(zone, dive.run.rng)
	rolled.known_identity = true
	rolled.known = false
	target.tile.treasures = [rolled] as Array[Treasure]
	target.tile.revealed = true
	return true


static func _within(dive: TurnResolver, tile: TrenchTile, rows: int) -> bool:
	if tile == null:
		return false
	var tile_depth := dive.trench.depth_of(tile)
	return tile_depth != -1 and absi(tile_depth - dive.depth) <= rows


static func _vent_nearby(dive: TurnResolver) -> bool:
	var here := dive.current_tile()
	if here != null and here.has_vent:
		return true
	return dive.adjacent_tiles().any(func(tile: TrenchTile) -> bool: return tile.has_vent)
