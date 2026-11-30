class_name RunLoop
extends RefCounted

## Orchestrates the 3-dive run: starts and ends dives, banks or drops loot, and
## collapses the trench between dives. The per-dive rules stay in TurnResolver.

var state := RunState.new()
var resolver := TurnResolver.new()


func _init(trench: TrenchGraph, gadget_seed: int = 0) -> void:
	resolver.run = state
	resolver.set_trench(trench)
	GadgetDeck.new(gadget_seed).attach(resolver)


func is_complete() -> bool:
	return state.dive_number >= RunState.DIVES_PER_RUN and not state.dive_active


## Quota tier once the run is over, Quota.NONE before that.
func final_tier() -> String:
	return Quota.tier_for(state.banked_points) if is_complete() else Quota.NONE


func begin_dive() -> bool:
	if state.dive_active or is_complete():
		return false
	state.dive_number += 1
	state.dive_active = true
	resolver.start_dive()
	return true


## Resolves a finished dive. Returns OUTCOME_OK (and changes nothing) while the
## diver is still in the trench.
func end_dive() -> String:
	if not state.dive_active or not (resolver.extracted or resolver.blacked_out):
		return TurnResolver.OUTCOME_OK
	var outcome := TurnResolver.OUTCOME_EXTRACTED
	if resolver.extracted:
		for treasure in resolver.carried:
			state.banked_points += treasure.points
	else:
		outcome = TurnResolver.OUTCOME_BLACKOUT
		resolver.trench.deposit_ruin_stack(resolver.carried)
	resolver.set_carried([] as Array[Treasure])
	state.dive_active = false
	if state.dive_number < RunState.DIVES_PER_RUN:
		resolver.trench.collapse()
	return outcome
