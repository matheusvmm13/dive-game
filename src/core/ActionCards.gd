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


## Tiles scanned: S at Level I, S + 2 at Level II (Deep-Array Ping).
static func sonar_scan_count(strength: int, level: int) -> int:
	return strength + (2 if level >= RunState.LEVEL_II else 0)


## Gadgets drawn (x) and kept (y) by a Sonar play (GDD §2 table).
static func sonar_gadget_draw(strength: int, level: int) -> Vector2i:
	if level >= RunState.LEVEL_II:
		if strength <= 2:
			return Vector2i(1, 1)
		if strength <= 4:
			return Vector2i(2, 1)
		return Vector2i(2, 2) if strength == 5 else Vector2i(3, 2)
	if strength <= 2:
		return Vector2i(0, 0)
	if strength <= 4:
		return Vector2i(1, 1)
	return Vector2i(2, 1) if strength == 5 else Vector2i(2, 2)


static func sonar_battery_bonus(strength: int, _level: int) -> int:
	return 1 if strength >= 5 else 0


## Conveyor Nudge: swap two adjacent cards after the shift.
static func sonar_nudge_available(strength: int, level: int) -> bool:
	return level >= RunState.LEVEL_II and strength >= 3


## Level I reaches down to Depth + 2S; Level II ("Deep-Array Ping") has no limit.
static func sonar_in_range(tile_depth: int, player_depth: int, strength: int, level: int) -> bool:
	return level >= RunState.LEVEL_II or tile_depth <= player_depth + 2 * strength


## Reach Claw (Level II, S >= 3): grab from an adjacent tile without moving.
static func salvage_reach_available(strength: int, level: int) -> bool:
	return level >= RunState.LEVEL_II and strength >= 3


## A second item: Level I only at exactly S5 (from the Ruin Stack underfoot),
## Level II from S5 up.
static func salvage_second_grab_available(strength: int, level: int) -> bool:
	if level >= RunState.LEVEL_II:
		return strength >= 5
	return strength == 5


## Level I at S5 chooses between the second item and the battery.
static func salvage_battery_bonus(strength: int, level: int, took_second_item: bool) -> int:
	if level >= RunState.LEVEL_II:
		return 1 if strength >= 5 else 0
	if strength == 5:
		return 0 if took_second_item else 1
	return 1 if strength >= 6 else 0


static func salvage_ignores_drain(strength: int) -> bool:
	return strength >= 6
