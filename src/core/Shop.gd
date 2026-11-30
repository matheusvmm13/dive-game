class_name Shop
extends RefCounted

## Submarine intermission purchases. Stateless: all state lives in RunState.

const UPGRADE_COSTS: Array[int] = [8, 12, 16]


## Open after dives 1 and 2, never mid-dive and not once the run is over.
static func is_open(state: RunState) -> bool:
	return not state.dive_active and state.dive_number >= 1 and state.dive_number < RunState.DIVES_PER_RUN


## Cost of the next card upgrade, or -1 once all upgrades are used.
static func upgrade_cost(state: RunState) -> int:
	var bought := state.upgraded_card_count()
	return UPGRADE_COSTS[bought] if bought < UPGRADE_COSTS.size() else -1


static func upgrade_card(state: RunState, card_id: String) -> bool:
	var cost := upgrade_cost(state)
	if not is_open(state) or cost == -1 or state.banked_points < cost:
		return false
	if not ConveyorState.DEFAULT_ORDER.has(card_id) or state.level_of(card_id) >= RunState.LEVEL_II:
		return false
	state.banked_points -= cost
	state.card_levels[card_id] = RunState.LEVEL_II
	return true
