class_name ActionCards
extends RefCounted

## Stateless card math. Effective strength S is SlotIndex + batteries spent.
## `level` is the card's level (1 or 2); Level II is a flat bonus per card.

const QUICK_HOOK_NONE := 0
const QUICK_HOOK_GRAB := 1
const QUICK_HOOK_BATTERY := 2


static func propellers_move_spaces(strength: int, weight: int, level: int = 1) -> int:
	var bonus := 1 if level >= RunState.LEVEL_II else 0
	return maxi(0, strength + bonus - weight)


## Twin Turbines (Level II) at S >= 4 ignores the Ocean Current push this turn.
static func propellers_cuts_currents(strength: int, level: int) -> bool:
	return level >= RunState.LEVEL_II and strength >= 4


## Load-Rated: carried weight never slows the winch.
static func tow_cable_ascend_spaces(strength: int, level: int = 1) -> int:
	if level >= RunState.LEVEL_II:
		return floori(strength / 2.0) + 1
	return ceili(strength / 2.0)


## Power Winch (Level II) Quick-Hook at S >= 4.
static func quick_hook_available(strength: int, level: int) -> bool:
	return level >= RunState.LEVEL_II and strength >= 4


## Highest dot tier Salvage can lift at strength S.
static func salvage_max_tier(strength: int, level: int = 1) -> int:
	var bonus := 1 if level >= RunState.LEVEL_II else 0
	return mini(4, strength + bonus)


static func rebreather_o2_gain(strength: int) -> int:
	return strength


## Net O2 over one full Rebreather cycle: it returns to the same slot after S
## turns (play from S, then S-1 other turns), each costing drain_per_turn.
static func rebreather_cycle_net_o2(slot_strength: int, drain_per_turn: int) -> int:
	return rebreather_o2_gain(slot_strength) - slot_strength * drain_per_turn


## Closed-Circuit Scrubber (Level II): this turn's drain drops by floor(S / 2).
static func rebreather_drain_reduction(strength: int, level: int) -> int:
	return floori(strength / 2.0) if level >= RunState.LEVEL_II else 0


## Every 2 O2 that would overflow the tank becomes a battery, up to 1 per turn
## (Level I) or 2 (Level II).
static func rebreather_overcharge_batteries(excess_o2: int, level: int) -> int:
	var cap := 2 if level >= RunState.LEVEL_II else 1
	return mini(floori(excess_o2 / 2.0), cap)
