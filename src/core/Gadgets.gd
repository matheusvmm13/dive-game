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
