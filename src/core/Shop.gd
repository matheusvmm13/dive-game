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


static func buy_gear(state: RunState, gear_id: String) -> bool:
	if not is_open(state) or not PassiveGear.COSTS.has(gear_id) or state.has_gear(gear_id):
		return false
	var cost: int = PassiveGear.COSTS[gear_id]
	if state.banked_points < cost:
		return false
	state.banked_points -= cost
	state.gear.append(gear_id)
	return true


## Up to OFFERS_PER_INTERMISSION distinct unowned items. The caller passes the
## RNG so runs can be seeded and tests stay deterministic.
static func gear_offers(state: RunState, rng: RandomNumberGenerator) -> Array[String]:
	var pool: Array[String] = []
	for id in PassiveGear.COSTS:
		if not state.has_gear(id):
			pool.append(id)
	var offers: Array[String] = []
	while offers.size() < PassiveGear.OFFERS_PER_INTERMISSION and not pool.is_empty():
		offers.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return offers
