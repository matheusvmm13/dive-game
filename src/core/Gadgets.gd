class_name Gadgets
extends RefCounted

## The eight one-time gadgets (GDD §4) and their exact effects. `use` validates
## the target first and only then mutates, so a refused use changes nothing.

const CONVEYOR_CLUTCH := "ConveyorClutch"
const REVERSE_GEAR := "ReverseGear"
const BALLAST_BALLOON := "BallastBalloon"
const HYDRO_ANCHOR := "HydroAnchor"
const THERMAL_SIPHON := "ThermalSiphon"
const SPARE_O2_CANISTER := "SpareO2Canister"
const MAGNETIC_GRAPPLE := "MagneticGrapple"
const EMERGENCY_OVERCLOCK := "EmergencyOverclock"

const ALL: Array[String] = [
	CONVEYOR_CLUTCH, REVERSE_GEAR, BALLAST_BALLOON, HYDRO_ANCHOR,
	THERMAL_SIPHON, SPARE_O2_CANISTER, MAGNETIC_GRAPPLE, EMERGENCY_OVERCLOCK,
]

const CLUTCH_SLOTS := 2
const HYDRO_RANGE := 4
const GRAPPLE_RANGE := 2
const SIPHON_O2 := 4
const CANISTER_O2 := 5
const CANISTER_CLUTCH_O2 := 6
const OVERCLOCK_COST := 2
const OVERCLOCK_BATTERIES := 2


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
			if dive.o2 <= CANISTER_CLUTCH_O2:
				dive.conveyor.gain_battery()
			dive.o2 = mini(dive.max_o2(), dive.o2 + CANISTER_O2)
			return true
		MAGNETIC_GRAPPLE:
			if not _within(dive, target.tile, GRAPPLE_RANGE) or target.tile.top_treasure() == null:
				return false
			dive.pick_up(target.tile, target.tile.top_treasure())
			return true
		EMERGENCY_OVERCLOCK:
			# Gadget O2 costs must leave at least 1 O2 behind.
			if dive.o2 <= OVERCLOCK_COST:
				return false
			dive.o2 -= OVERCLOCK_COST
			for _i in OVERCLOCK_BATTERIES:
				dive.conveyor.gain_battery()
			return true
	return false


## True when the tile exists and lies within `rows` depth rows of the diver,
## whichever fork lane it is in.
static func _within(dive: TurnResolver, tile: TrenchTile, rows: int) -> bool:
	if tile == null:
		return false
	var tile_depth := dive.trench.depth_of(tile, dive.lane_choices)
	return tile_depth != -1 and absi(tile_depth - dive.depth) <= rows


## Dormant vents count: the Siphon re-taps a spent vent.
static func _vent_nearby(dive: TurnResolver) -> bool:
	var here := dive.current_tile()
	if here != null and here.has_vent:
		return true
	return dive.adjacent_tiles().any(func(tile: TrenchTile): return tile.has_vent)
