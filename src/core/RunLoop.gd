class_name RunLoop
extends RefCounted

## One level: X dives to reach the Research Point quota. Owns the persistent
## RunState, the trench that changes between dives, and the Reward Draft.
##
## BETWEEN -> DIVING -> (surfaced) DRAFT -> BETWEEN, or (blackout) -> BETWEEN,
## ending in WON once the quota is met or LOST when the dives run out.

enum Phase { BETWEEN, DIVING, DRAFT, WON, LOST }

var state := RunState.new()
var trench: TrenchGraph
var resolver := TurnResolver.new()
var deck: GadgetDeck
var phase: Phase = Phase.BETWEEN
var draft: Array[RewardCard] = []
var last_dive_points: int = 0
var last_outcome: String = ""
## How the trench changed when the last dive ended (null before the first dive ends).
var last_collapse: CollapsePlan = null


func _init(graph: TrenchGraph, level: LevelConfig = LevelConfig.new(), seed_value: int = 0) -> void:
	trench = graph
	state.level = level
	deck = GadgetDeck.new(seed_value)
	resolver.run = state
	resolver.set_trench(trench)
	deck.attach(resolver)


func dives_left() -> int:
	return state.level.dives - state.dive_number


func begin_dive() -> bool:
	if phase != Phase.BETWEEN or dives_left() <= 0:
		return false
	state.dive_number += 1
	state.dive_active = true
	resolver.start_dive()
	resolver.begin_turn()
	phase = Phase.DIVING
	return true


## Settles a finished dive: bank and draft on a safe return, or leave the loot in
## a Ruin Stack after a blackout. Does nothing while the dive is still running.
func end_dive() -> void:
	if phase != Phase.DIVING or not resolver.is_over():
		return
	state.dive_active = false
	last_outcome = resolver.outcome()
	state.starting_belt = []
	last_collapse = trench.collapse()
	if resolver.extracted:
		last_dive_points = resolver.carried_points()
		state.research_points += last_dive_points
		resolver.set_carried([] as Array[Treasure])
		draft = RewardDraft.offer(last_dive_points, state, deck)
		phase = Phase.DRAFT
		return
	last_dive_points = 0
	trench.deposit_ruin_stack(resolver.carried)
	resolver.set_carried([] as Array[Treasure])
	phase = _phase_after_dive()


func choose_reward(index: int) -> bool:
	if phase != Phase.DRAFT or index < 0 or index >= draft.size():
		return false
	if not RewardDraft.apply(draft[index], state):
		return false
	draft = []
	phase = _phase_after_dive()
	return true


func _phase_after_dive() -> Phase:
	if state.research_points >= state.level.quota:
		return Phase.WON
	if dives_left() <= 0:
		return Phase.LOST
	return Phase.BETWEEN
