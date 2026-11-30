class_name Gadgets
extends RefCounted

## The eight one-time gadgets (GDD §4). Ids only here; effects are added below.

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
