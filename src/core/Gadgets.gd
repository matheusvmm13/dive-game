class_name Gadgets
extends RefCounted

## The one-time Gadget Cards. Playing one does not shift the conveyor. The locked
## rules fix rarity tiers (Common / Rare) but not the catalogue, so the eight
## gadgets of the earlier design are kept and split four and four.

const CONVEYOR_CLUTCH := "ConveyorClutch"
const REVERSE_GEAR := "ReverseGear"
const BALLAST_BALLOON := "BallastBalloon"
const HYDRO_ANCHOR := "HydroAnchor"
const THERMAL_SIPHON := "ThermalSiphon"
const SPARE_O2_CANISTER := "SpareO2Canister"
const MAGNETIC_GRAPPLE := "MagneticGrapple"
const EMERGENCY_OVERCLOCK := "EmergencyOverclock"

const COMMON: Array[String] = [SPARE_O2_CANISTER, REVERSE_GEAR, EMERGENCY_OVERCLOCK, THERMAL_SIPHON]
const RARE: Array[String] = [CONVEYOR_CLUTCH, BALLAST_BALLOON, HYDRO_ANCHOR, MAGNETIC_GRAPPLE]
const ALL: Array[String] = [
	SPARE_O2_CANISTER, REVERSE_GEAR, EMERGENCY_OVERCLOCK, THERMAL_SIPHON,
	CONVEYOR_CLUTCH, BALLAST_BALLOON, HYDRO_ANCHOR, MAGNETIC_GRAPPLE,
]

const CLUTCH_SLOTS := 2
const HYDRO_RANGE := 4
const GRAPPLE_RANGE := 2
const SIPHON_O2 := 4
const CANISTER_O2 := 5
const CANISTER_POWER_CELL_O2 := 6
const OVERCLOCK_COST := 2
const OVERCLOCK_POWER_CELLS := 2


## Validates the target first and only then mutates, so a refused use changes nothing.
static func use(dive: TurnResolver, gadget_id: String, target: GadgetTarget) -> bool:
	match gadget_id:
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
		SPARE_O2_CANISTER:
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
			# Gadget oxygen costs must leave at least 1 oxygen behind.
			if dive.o2 <= OVERCLOCK_COST:
				return false
			dive.o2 -= OVERCLOCK_COST
			dive.conveyor.gain_power_cell(OVERCLOCK_POWER_CELLS)
			return true
	return false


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
