class_name RunLoop
extends RefCounted

## One level: X dives to reach the Archive Point quota. Owns the persistent
## RunState, the trench that changes between dives, and the Salvage Press.
##
## BETWEEN -> DIVING -> (surfaced with relics) WORKBENCH -> BETWEEN, or (surfaced
## empty-handed, or blackout) -> BETWEEN, ending in WON once the quota is met or LOST
## when the dives run out. A blackout never opens the bench.

enum Phase { BETWEEN, DIVING, WORKBENCH, WON, LOST }

var state := RunState.new()
var trench: TrenchGraph
var resolver := TurnResolver.new()
var deck: ToolDeck
var phase: Phase = Phase.BETWEEN
## Set when a stratum loss or a Vault win ends the run. There is no retry.
var run_over: bool = false
var run_won: bool = false
## The Salvage Press while a surfaced backpack waits to be banked or melted.
var bench: SortingBench = null
## Points the last surfacing carried (before banking or melting).
var last_dive_points: int = 0
var last_banked_points: int = 0
var last_melted_count: int = 0
var last_outcome: String = ""
## How the trench changed when the last dive ended (null before the first dive ends).
var last_collapse: CollapsePlan = null


func _init(graph: TrenchGraph, level: StratumConfig = StratumConfig.new(), seed_value: int = 0) -> void:
	trench = graph
	state.level = level
	deck = ToolDeck.new(seed_value)
	state.rng.seed = seed_value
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
	if state.dive_number == 1 and state.stratum_index >= 1 and not state.training:
		state.codex.note_stratum_start(state.stratum_index)
	resolver.start_dive()
	resolver.begin_turn()
	phase = Phase.DIVING
	return true


## Settles a finished dive: a safe return opens the Salvage Press for the backpack
## (or goes straight on when it is empty); a blackout leaves the loot in a Ruin Stack.
## Does nothing while the dive is still running.
func end_dive() -> void:
	if phase != Phase.DIVING or not resolver.is_over():
		return
	state.dive_active = false
	last_outcome = resolver.outcome()
	state.starting_belt = []
	last_collapse = trench.collapse()
	last_banked_points = 0
	last_melted_count = 0
	if resolver.extracted:
		last_dive_points = resolver.carried_points()
		var haul: Array[Treasure] = resolver.carried.duplicate()
		resolver.set_carried([] as Array[Treasure])
		if haul.is_empty():
			phase = _phase_after_dive()
			return
		bench = SortingBench.new(haul, state, deck)
		phase = Phase.WORKBENCH
		return
	last_dive_points = 0
	trench.deposit_lost_loot(resolver.carried)
	resolver.set_carried([] as Array[Treasure])
	phase = _phase_after_dive()


## Confirms the Salvage Press once every relic is banked or melted.
func confirm_workbench() -> bool:
	if phase != Phase.WORKBENCH or not bench.confirm():
		return false
	last_banked_points = bench.banked_points()
	last_melted_count = bench.melt_count()
	bench = null
	phase = _phase_after_dive()
	return true


## Won stratum, not the Vault: a new trench, no Lost Loot, empty tool hand,
## 0 Power Cells. Lasting upgrades and the run AP total stay.
func advance_stratum() -> bool:
	if phase != Phase.WON:
		return false
	if state.stratum_index < 1 or state.stratum_index >= StratumTable.count():
		return false
	var next := state.stratum_index + 1
	state.begin_stratum(next)
	trench = StratumTable.trench_for(state.run_seed, next)
	resolver.set_trench(trench)
	state.hand = ToolHand.new()
	resolver.conveyor.power_cells = 0
	bench = null
	last_collapse = null
	phase = Phase.BETWEEN
	return true


func _phase_after_dive() -> Phase:
	if state.archive_points >= state.level.quota:
		if state.stratum_index >= StratumTable.count():
			run_over = true
			run_won = true
		return Phase.WON
	if dives_left() <= 0:
		run_over = true
		run_won = false
		return Phase.LOST
	return Phase.BETWEEN
