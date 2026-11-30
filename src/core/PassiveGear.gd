class_name PassiveGear
extends RefCounted

## Permanent submarine upgrades, bought with banked points. Effects are applied
## by TurnResolver where they matter; this file only names and prices them.

const TITANIUM_FINS := "TitaniumFins"
const AUX_O2_TANK := "AuxO2Tank"
const CAPACITOR_HARNESS := "CapacitorHarness"
const PRESSURE_EXOSUIT := "PressureExosuit"
const SALVAGE_MAGNET := "SalvageMagnet"

const COSTS := {
	TITANIUM_FINS: 8,
	AUX_O2_TANK: 10,
	CAPACITOR_HARNESS: 8,
	PRESSURE_EXOSUIT: 12,
	SALVAGE_MAGNET: 14,
}

const OFFERS_PER_INTERMISSION := 3
const AUX_O2_TANK_MAX_O2 := 29
const CAPACITOR_START_BATTERIES := 2
