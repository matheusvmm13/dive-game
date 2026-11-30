class_name DisplayNames
extends RefCounted

## Player-facing text for ids, in the GDD's wording.

const CARD_TITLES := {
	ConveyorState.ID_TOW: "Tow Cable",
	ConveyorState.ID_REBREATHER: "Rebreather",
	ConveyorState.ID_SALVAGE: "Salvage",
	ConveyorState.ID_SONAR: "Sonar",
	ConveyorState.ID_PROPELLERS: "Propellers",
}
const CARD_SHORT := {
	ConveyorState.ID_TOW: "TOW",
	ConveyorState.ID_REBREATHER: "O2",
	ConveyorState.ID_SALVAGE: "SLV",
	ConveyorState.ID_SONAR: "SNR",
	ConveyorState.ID_PROPELLERS: "PRP",
}
const CARD_UPGRADES := {
	ConveyorState.ID_TOW: "Power Winch",
	ConveyorState.ID_REBREATHER: "Closed-Circuit Scrubber",
	ConveyorState.ID_SALVAGE: "Hydraulic Claw",
	ConveyorState.ID_SONAR: "Deep-Array Ping",
	ConveyorState.ID_PROPELLERS: "Twin Turbines",
}

const GADGET_TITLES := {
	Gadgets.CONVEYOR_CLUTCH: "Conveyor Clutch",
	Gadgets.REVERSE_GEAR: "Reverse Gear",
	Gadgets.BALLAST_BALLOON: "Ballast Balloon",
	Gadgets.HYDRO_ANCHOR: "Hydro-Anchor",
	Gadgets.THERMAL_SIPHON: "Thermal Siphon",
	Gadgets.SPARE_O2_CANISTER: "Spare O2 Canister",
	Gadgets.MAGNETIC_GRAPPLE: "Magnetic Grapple",
	Gadgets.EMERGENCY_OVERCLOCK: "Emergency Overclock",
}
const GADGET_HINTS := {
	Gadgets.CONVEYOR_CLUTCH: "Tap a slot: it jumps 2 right",
	Gadgets.REVERSE_GEAR: "Swap slot 1 and slot 5",
	Gadgets.BALLAST_BALLOON: "Tap loot: weight and O2 drain 0",
	Gadgets.HYDRO_ANCHOR: "Tap a current within 4 rows: flip it",
	Gadgets.THERMAL_SIPHON: "Next to a vent: +4 O2",
	Gadgets.SPARE_O2_CANISTER: "+5 O2 (+1 battery at 6 or less)",
	Gadgets.MAGNETIC_GRAPPLE: "Tap a tile within 2 rows: pull its loot",
	Gadgets.EMERGENCY_OVERCLOCK: "Pay 2 O2 for 2 batteries",
}

const GEAR_TITLES := {
	PassiveGear.TITANIUM_FINS: "Titanium Fins",
	PassiveGear.AUX_O2_TANK: "Aux O2 Tank",
	PassiveGear.CAPACITOR_HARNESS: "Capacitor Harness",
	PassiveGear.PRESSURE_EXOSUIT: "Pressure Exosuit",
	PassiveGear.SALVAGE_MAGNET: "Salvage Magnet",
}
const GEAR_EFFECTS := {
	PassiveGear.TITANIUM_FINS: "-1 weight for Propellers",
	PassiveGear.AUX_O2_TANK: "Max O2 29",
	PassiveGear.CAPACITOR_HARNESS: "Start dives with 2 batteries",
	PassiveGear.PRESSURE_EXOSUIT: "Deep loot drains 1, not 2",
	PassiveGear.SALVAGE_MAGNET: "First grab each dive is weightless",
}

const QUOTA_TITLES := {
	Quota.GOLD: "GOLD",
	Quota.SILVER: "SILVER",
	Quota.BRONZE: "BRONZE",
	Quota.DEFEAT: "QUOTA MISSED",
}


const REASONS := {
	TurnReport.REASON_DIVE_OVER: "This dive is over",
	TurnReport.REASON_SUBMARINE_LOCK: "At the sub: dive with Propellers",
	TurnReport.REASON_GADGET: "That gadget can't be used now",
	TurnReport.REASON_CARD: "Can't play that card now",
	TurnReport.REASON_TARGET: "Pick a valid target",
}


static func reason(code: String) -> String:
	return REASONS.get(code, "Can't do that now")


static func card(id: String) -> String:
	return CARD_TITLES.get(id, "")


static func card_short(id: String) -> String:
	return CARD_SHORT.get(id, "")


static func card_upgrade(id: String) -> String:
	return CARD_UPGRADES.get(id, "")


static func gadget(id: String) -> String:
	return GADGET_TITLES.get(id, "")


## "Hydro-Anchor" -> "HA": the first letter of each word, for the tray buttons.
static func gadget_initials(id: String) -> String:
	var initials := ""
	for word in gadget(id).replace("-", " ").split(" "):
		initials += word.substr(0, 1)
	return initials


static func gadget_hint(id: String) -> String:
	return GADGET_HINTS.get(id, "")


static func gear(id: String) -> String:
	return GEAR_TITLES.get(id, "")


static func gear_effect(id: String) -> String:
	return GEAR_EFFECTS.get(id, "")


static func quota(tier: String) -> String:
	return QUOTA_TITLES.get(tier, "")
