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
const CARD_LABELS := {
	ConveyorState.ID_TOW: "TOW",
	ConveyorState.ID_REBREATHER: "BREATHE",
	ConveyorState.ID_SALVAGE: "SALVAGE",
	ConveyorState.ID_SONAR: "SONAR",
	ConveyorState.ID_PROPELLERS: "PROPS",
}
const CARD_SHORT := {
	ConveyorState.ID_TOW: "TOW",
	ConveyorState.ID_REBREATHER: "O2",
	ConveyorState.ID_SALVAGE: "SLV",
	ConveyorState.ID_SONAR: "SNR",
	ConveyorState.ID_PROPELLERS: "PRP",
}
const CARD_LEVEL_TWO := {
	ConveyorState.ID_TOW: "Pull X+2 tiles up, 1 O2 per 2 tiles",
	ConveyorState.ID_REBREATHER: "+X O2 and skip relic drain next turn",
	ConveyorState.ID_SALVAGE: "Lift X+2 dots, or drop for +X+2 O2",
	ConveyorState.ID_SONAR: "Reveal X+2 tiles; +1 Power Cell on a 4 or 5 dot",
	ConveyorState.ID_PROPELLERS: "Ignore weight: move up to X",
}

const GADGET_TITLES := {
	Tools.CONVEYOR_CLUTCH: "Conveyor Clutch",
	Tools.REVERSE_GEAR: "Reverse Gear",
	Tools.BALLAST_BALLOON: "Ballast Balloon",
	Tools.HYDRO_ANCHOR: "Hydro-Anchor",
	Tools.THERMAL_SIPHON: "Thermal Siphon",
	Tools.SPARE_TANK: "Spare Tank",
	Tools.MAGNETIC_GRAPPLE: "Magnetic Grapple",
	Tools.EMERGENCY_OVERCLOCK: "Emergency Overclock",
	Tools.PING: "Ping",
	Tools.LOADED_DICE: "Loaded Dice",
	Tools.LIFT_BAG: "Lift Bag",
	Tools.CHARGE_PICK: "Charge Pick",
}
const GADGET_HINTS := {
	Tools.CONVEYOR_CLUTCH: "Tap a slot: it jumps 2 right",
	Tools.REVERSE_GEAR: "Swap slot 1 and slot 5",
	Tools.BALLAST_BALLOON: "Tap loot: weight and O2 drain 0",
	Tools.HYDRO_ANCHOR: "Tap a current within 4 tiles: flip it",
	Tools.THERMAL_SIPHON: "Next to a vent: +4 O2",
	Tools.SPARE_TANK: "+5 O2 (+1 Power Cell at 6 or less)",
	Tools.MAGNETIC_GRAPPLE: "Tap a tile within 2 tiles: pull its loot",
	Tools.EMERGENCY_OVERCLOCK: "Pay 2 O2 for 2 Power Cells",
	Tools.PING: "Nearest hidden relic: tier and identity",
	Tools.LOADED_DICE: "Re-roll a hidden relic within 3 tiles",
	Tools.LIFT_BAG: "+1 Backpack Slot this dive",
	Tools.CHARGE_PICK: "Smash coral or clear a snag within 1 tile",
}

const MODULE_TITLES := {}
const MODULE_EFFECTS := {}

const REASONS := {
	TurnReport.REASON_DIVE_OVER: "This dive is over",
	TurnReport.REASON_GADGET: "That tool can't be used now",
	TurnReport.REASON_CARD: "Can't play that card now",
	TurnReport.REASON_TARGET: "Pick a valid target",
	TurnReport.REASON_POWER_CELLS: "Not enough Power Cells",
	TurnReport.REASON_FLUSH: "Only slots 3-5 can be flushed",
}


## In-world names that are not tiles, cards or tools (GDD section 2, "every in-world name has a tooltip").
const ACTION_LABELS := {
	"slot_1": "Cartridge 1", "slot_2": "Cartridge 2", "slot_3": "Cartridge 3", "slot_4": "Cartridge 4", "slot_5": "Cartridge 5",
	"preview_up": "Preview up", "preview_down": "Preview down", "confirm": "Confirm", "cancel": "Cancel or pause",
	"flush": "Flush", "add_power_cell": "Add Power Cell", "tools": "Tool hand", "cycle_backpack": "Next relic",
	"pause": "Pause", "legend": "Legend", "archive_all": "Archive all",
}

const TERMS := {
	"power_cell": ["Power Cell", "+1 strength for one card. Flushing slot 5 earns one."],
	"ap": ["Archive Points (AP)", "Your only score. Archive relics at the Sorting Bench to reach the quota."],
	"lost_loot": ["Lost Loot", "A blackout drops every carried relic here. It takes one backpack slot."],
	"bench": ["Sorting Bench", "Archive a relic for AP, or Scrap it for one pick from 3."],
	"archive_pick": ["Archive Pick", "The tool or upgrade you take for scrapping a relic."],
	"drain": ["Drain", "Oxygen lost each turn: 1 plus the relics you carry."],
	"o2": ["Oxygen", "At 0 the dive ends in a blackout."],
	"backpack": ["Backpack", "Relics you carry. Each one adds 1 to the drain."],
	"depth": ["Depth", "How many tiles down you are. The dive ends when you surface or black out."],
}


## `{title, body}` of the tooltip for an in-world name. `kind` is &"tile", &"card", &"tool"
## or &"term"; an unknown name gives {}.
static func tip(kind: StringName, id: String) -> Dictionary:
	match kind:
		&"tile":
			var tile_def: Resource = load("res://assets/data/tiles/%s.tres" % id) if ResourceLoader.exists("res://assets/data/tiles/%s.tres" % id) else null
			if tile_def != null:
				return {"title": tile_def.display_name, "body": tile_def.tooltip}
		&"card":
			var card_def: Resource = load("res://assets/data/cards/%s.tres" % id) if ResourceLoader.exists("res://assets/data/cards/%s.tres" % id) else null
			if card_def != null:
				return {"title": card_def.display_name, "body": card_def.tooltip}
		&"tool":
			if GADGET_TITLES.has(id):
				return {"title": GADGET_TITLES[id], "body": GADGET_HINTS.get(id, "")}
		&"term":
			if TERMS.has(id):
				return {"title": TERMS[id][0], "body": TERMS[id][1]}
	return {}


static func key_action(action: String) -> String:
	return ACTION_LABELS.get(action, action.capitalize())


static func reason(code: String) -> String:
	return REASONS.get(code, "Can't do that now")


static func card(id: String) -> String:
	return CARD_TITLES.get(id, "")


## The name printed on the card face (fits a 48 px card in the pixel font).
static func card_label(id: String) -> String:
	return CARD_LABELS.get(id, "")


static func card_short(id: String) -> String:
	return CARD_SHORT.get(id, "")


## "Tow Cable II": the locked rules name the upgrade by its level only.
static func card_upgrade(id: String) -> String:
	return card(id) + " II" if CARD_TITLES.has(id) else ""


## What the Level II card does, in the locked rules' words.
static func card_level_two(id: String) -> String:
	return CARD_LEVEL_TWO.get(id, "")


static func tool(id: String) -> String:
	return GADGET_TITLES.get(id, "")


## "Hydro-Anchor" -> "HA": the first letter of each word, for the tray buttons.
static func tool_initials(id: String) -> String:
	var initials := ""
	for word in tool(id).replace("-", " ").split(" "):
		initials += word.substr(0, 1)
	return initials


static func tool_hint(id: String) -> String:
	return GADGET_HINTS.get(id, "")


static func module(id: String) -> String:
	return MODULE_TITLES.get(id, "")


static func module_effect(id: String) -> String:
	return MODULE_EFFECTS.get(id, "")


static func reward_title(reward: RewardCard) -> String:
	match reward.kind:
		RewardCard.Kind.GADGET:
			return tool(reward.id)
		RewardCard.Kind.SUIT_O2:
			return "Oxygen Tank +3"
		RewardCard.Kind.SUIT_POWER_CELL:
			return "Power Cell Slot +1"
		RewardCard.Kind.UPGRADE:
			return card_upgrade(reward.id)
		RewardCard.Kind.MODULE:
			return module(reward.id)
	return ""


static func reward_detail(reward: RewardCard) -> String:
	match reward.kind:
		RewardCard.Kind.GADGET:
			return tool_hint(reward.id)
		RewardCard.Kind.SUIT_O2:
			return "Permanent: +3 Max O2"
		RewardCard.Kind.SUIT_POWER_CELL:
			return "Permanent: hold 1 more Power Cell"
		RewardCard.Kind.UPGRADE:
			return card_level_two(reward.id)
		RewardCard.Kind.MODULE:
			return module_effect(reward.id)
	return ""


static func level_result(won: bool) -> String:
	return "QUOTA MET" if won else "QUOTA MISSED"


const LEGEND := {
	"Air": "Air. At zero you black out.",
	"Drain": "Drain: air lost each turn, 1 plus the relics you carry.",
	"Depth": "Depth. Deeper ledges hold better relics.",
	"Quota": "Quota: points to bank to clear the stratum.",
	"Cartridge": "Cartridge. Its slot number is its power. A played one goes to slot 1, the rest slide right.",
	"PowerCell": "Power Cell: add one to a cartridge for more power.",
	"Tier": "Relic tier: the shape and the number show its worth.",
	"Fork": "Fork: pick the left or the right ledge.",
	"Hatch": "Hatch: surface to bank what you carry.",
	"Fatal": "X: a move here would black you out.",
}


## The one-line explanation of a legend row (REQ-UI-013 wording, shown once).
static func legend_line(row: StringName) -> String:
	return LEGEND.get(String(row), "")
