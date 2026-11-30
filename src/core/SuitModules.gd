class_name SuitModules
extends RefCounted

## Passive Suit Modules (16+ point Reward Draft). The locked rules name the card
## type but not its contents; these three are retained from the earlier gear list.

const TITANIUM_FINS := "TitaniumFins"
const CAPACITOR_HARNESS := "CapacitorHarness"
const SALVAGE_MAGNET := "SalvageMagnet"

const ALL: Array[String] = [TITANIUM_FINS, CAPACITOR_HARNESS, SALVAGE_MAGNET]

## Capacitor Harness: every dive starts with at least this many batteries.
const CAPACITOR_START_BATTERIES := 2
